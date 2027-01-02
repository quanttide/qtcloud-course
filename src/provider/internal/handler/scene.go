package handler

import (
	"encoding/json"
	"net/http"

	"github.com/quanttide/qtcloud-course-provider/internal/domain"
)

// SceneHandler 提供 Scene / Section（场景 / 环节）的 CRUD：新旧两份路由共用同一存储。
type SceneHandler struct {
	store       SceneStorer
	lessonStore LessonStorer
}

func NewSceneHandler(s SceneStorer, ls LessonStorer) *SceneHandler {
	return &SceneHandler{store: s, lessonStore: ls}
}

// ListByLesson 列出指定课时的所有场景（旧名路由 /scenes，响应带 Deprecation 头）。
// GET /lessons/{lessonId}/scenes
func (h *SceneHandler) ListByLesson(w http.ResponseWriter, r *http.Request) {
	markDeprecated(w)
	h.listByLesson(w, r)
}

// listByLesson 是课时场景清单读取核心：新名 /sections 与旧名 /scenes 共用。
func (h *SceneHandler) listByLesson(w http.ResponseWriter, r *http.Request) {
	lessonID := r.PathValue("lessonId")
	if _, ok := h.lessonStore.Get(lessonID); !ok {
		http.Error(w, `{"error":"lesson not found"}`, http.StatusNotFound)
		return
	}
	setETag(w, h.store.ETag())
	writeJSON(w, http.StatusOK, normalizeSceneCopies(sortedBySortOrder(h.store.ListWhere("lessonId", lessonID))))
}

// CreateByLesson 在指定课时下创建场景（旧名路由 /scenes，响应带 Deprecation 头）。
// POST /lessons/{lessonId}/scenes
func (h *SceneHandler) CreateByLesson(w http.ResponseWriter, r *http.Request) {
	markDeprecated(w)
	h.createByLesson(w, r)
}

// createByLesson 是课时场景创建核心：新名 /sections 与旧名 /scenes 共用。
func (h *SceneHandler) createByLesson(w http.ResponseWriter, r *http.Request) {
	lessonID := r.PathValue("lessonId")
	if _, ok := h.lessonStore.Get(lessonID); !ok {
		http.Error(w, `{"error":"lesson not found"}`, http.StatusNotFound)
		return
	}
	var sc domain.Scene
	if err := json.NewDecoder(r.Body).Decode(&sc); err != nil {
		http.Error(w, `{"error":"invalid request body"}`, http.StatusBadRequest)
		return
	}
	sc.LessonID = lessonID
	domain.NormalizeScene(&sc)
	created := h.store.Create(&sc)
	setETag(w, h.store.ETag())
	writeJSON(w, http.StatusCreated, created)
}

// Get GET /scenes/{id}（旧名路由，响应带 Deprecation 头）。
func (h *SceneHandler) Get(w http.ResponseWriter, r *http.Request) {
	markDeprecated(w)
	h.get(w, r)
}

// get 是场景读取核心：新名 /sections/{id} 与旧名 /scenes/{id} 共用。
func (h *SceneHandler) get(w http.ResponseWriter, r *http.Request) {
	id := r.PathValue("id")
	sc, ok := h.store.Get(id)
	if !ok {
		http.Error(w, `{"error":"scene not found"}`, http.StatusNotFound)
		return
	}
	setETag(w, h.store.ETag())
	writeJSON(w, http.StatusOK, normalizeSceneCopy(sc))
}

// Update PUT /scenes/{id}（旧名路由，响应带 Deprecation 头）。
func (h *SceneHandler) Update(w http.ResponseWriter, r *http.Request) {
	markDeprecated(w)
	h.update(w, r)
}

// update 是场景更新核心：新名 /sections/{id} 与旧名 /scenes/{id} 共用。
func (h *SceneHandler) update(w http.ResponseWriter, r *http.Request) {
	id := r.PathValue("id")
	if !requireIfMatch(w, r, h.store.ETag()) {
		return
	}
	var sc domain.Scene
	if err := json.NewDecoder(r.Body).Decode(&sc); err != nil {
		http.Error(w, `{"error":"invalid request body"}`, http.StatusBadRequest)
		return
	}
	existing, ok := h.store.Get(id)
	if !ok {
		http.Error(w, `{"error":"scene not found"}`, http.StatusNotFound)
		return
	}
	if sc.LessonID == "" {
		sc.LessonID = existing.LessonID
	}
	if _, ok := h.lessonStore.Get(sc.LessonID); !ok {
		http.Error(w, `{"error":"lesson not found"}`, http.StatusBadRequest)
		return
	}
	domain.NormalizeScene(&sc)
	sc.ID = id
	updated, ok := h.store.Update(&sc)
	if !ok {
		http.Error(w, `{"error":"scene not found"}`, http.StatusNotFound)
		return
	}
	setETag(w, h.store.ETag())
	writeJSON(w, http.StatusOK, normalizeSceneCopy(updated))
}

// Delete DELETE /scenes/{id}（旧名路由，响应带 Deprecation 头）。
func (h *SceneHandler) Delete(w http.ResponseWriter, r *http.Request) {
	markDeprecated(w)
	h.delete(w, r)
}

// delete 是场景删除核心：新名 /sections/{id} 与旧名 /scenes/{id} 共用。
func (h *SceneHandler) delete(w http.ResponseWriter, r *http.Request) {
	// 支持两种路径：/scenes/{id} 和 /lessons/{lessonId}/scenes/{id}
	id := r.PathValue("id")
	if !h.store.Delete(id) {
		http.Error(w, `{"error":"scene not found"}`, http.StatusNotFound)
		return
	}
	setETag(w, h.store.ETag())
	w.WriteHeader(http.StatusNoContent)
}

// ListSectionsByLesson GET /lessons/{lessonId}/sections（环节，新名；与 /scenes 同存储）。
func (h *SceneHandler) ListSectionsByLesson(w http.ResponseWriter, r *http.Request) {
	h.listByLesson(w, r)
}

// CreateSectionByLesson POST /lessons/{lessonId}/sections（环节，新名；与 /scenes 同存储）。
func (h *SceneHandler) CreateSectionByLesson(w http.ResponseWriter, r *http.Request) {
	h.createByLesson(w, r)
}

// GetSection GET /sections/{id}（环节，新名；与 /scenes/{id} 同存储）。
func (h *SceneHandler) GetSection(w http.ResponseWriter, r *http.Request) { h.get(w, r) }

// UpdateSection PUT /sections/{id}（环节，新名；与 /scenes/{id} 同存储）。
func (h *SceneHandler) UpdateSection(w http.ResponseWriter, r *http.Request) { h.update(w, r) }

// DeleteSection DELETE /sections/{id}（环节，新名；与 /scenes/{id} 同存储）。
func (h *SceneHandler) DeleteSection(w http.ResponseWriter, r *http.Request) { h.delete(w, r) }
