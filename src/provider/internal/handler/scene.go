package handler

import (
	"encoding/json"
	"net/http"

	"github.com/quanttide/qtcloud-course-provider/internal/domain"
)

type SceneHandler struct {
	store       SceneStorer
	lessonStore LessonStorer
}

func NewSceneHandler(s SceneStorer, ls LessonStorer) *SceneHandler {
	return &SceneHandler{store: s, lessonStore: ls}
}

// ListByLesson 列出指定课时的所有场景。
// GET /lessons/{lessonId}/scenes
func (h *SceneHandler) ListByLesson(w http.ResponseWriter, r *http.Request) {
	lessonID := r.PathValue("lessonId")
	if _, ok := h.lessonStore.Get(lessonID); !ok {
		http.Error(w, `{"error":"lesson not found"}`, http.StatusNotFound)
		return
	}
	setETag(w, h.store.ETag())
	writeJSON(w, http.StatusOK, sortedBySortOrder(h.store.ListWhere("lessonId", lessonID)))
}

// CreateByLesson 在指定课时下创建场景。
// POST /lessons/{lessonId}/scenes
func (h *SceneHandler) CreateByLesson(w http.ResponseWriter, r *http.Request) {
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
	created := h.store.Create(&sc)
	setETag(w, h.store.ETag())
	writeJSON(w, http.StatusCreated, created)
}

func (h *SceneHandler) Get(w http.ResponseWriter, r *http.Request) {
	id := r.PathValue("id")
	sc, ok := h.store.Get(id)
	if !ok {
		http.Error(w, `{"error":"scene not found"}`, http.StatusNotFound)
		return
	}
	setETag(w, h.store.ETag())
	writeJSON(w, http.StatusOK, sc)
}

func (h *SceneHandler) Update(w http.ResponseWriter, r *http.Request) {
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
	sc.ID = id
	updated, ok := h.store.Update(&sc)
	if !ok {
		http.Error(w, `{"error":"scene not found"}`, http.StatusNotFound)
		return
	}
	setETag(w, h.store.ETag())
	writeJSON(w, http.StatusOK, updated)
}

func (h *SceneHandler) Delete(w http.ResponseWriter, r *http.Request) {
	// 支持两种路径：/scenes/{id} 和 /lessons/{lessonId}/scenes/{id}
	id := r.PathValue("id")
	if !h.store.Delete(id) {
		http.Error(w, `{"error":"scene not found"}`, http.StatusNotFound)
		return
	}
	setETag(w, h.store.ETag())
	w.WriteHeader(http.StatusNoContent)
}
