package handler

import (
	"encoding/json"
	"net/http"

	"github.com/quanttide/qtcloud-course-provider/internal/domain"
)

// BlueprintHandler 提供课程蓝图（章结构与章内课时顺序）的读写。
// 主键 = courseId，一门课一份蓝图；蓝图不含例子名物，换例子一行不动。
type BlueprintHandler struct {
	store       BlueprintStorer
	courseStore CourseStorer
	lessonStore LessonStorer
}

// NewBlueprintHandler 创建课程蓝图 handler。
func NewBlueprintHandler(s BlueprintStorer, cs CourseStorer, ls LessonStorer) *BlueprintHandler {
	return &BlueprintHandler{store: s, courseStore: cs, lessonStore: ls}
}

// Get GET /courses/{courseId}/blueprint：课程蓝图（旧名路由，响应带 Deprecation 头）。
func (h *BlueprintHandler) Get(w http.ResponseWriter, r *http.Request) {
	markDeprecated(w)
	h.get(w, r)
}

// get 是课程蓝图读取核心：新名路由 /outline 与旧名路由 /blueprint 共用。
func (h *BlueprintHandler) get(w http.ResponseWriter, r *http.Request) {
	bp, ok := h.store.Get(r.PathValue("courseId"))
	if !ok {
		http.Error(w, `{"error":"blueprint not found"}`, http.StatusNotFound)
		return
	}
	setETag(w, h.store.ETag())
	writeJSON(w, http.StatusOK, domain.NormalizeOutline(bp))
}

// Put PUT /courses/{courseId}/blueprint：更新课程蓝图（不存在则创建；旧名路由，响应带 Deprecation 头）。
func (h *BlueprintHandler) Put(w http.ResponseWriter, r *http.Request) {
	markDeprecated(w)
	h.put(w, r)
}

// put 是课程蓝图写入核心：新名路由 /outline 与旧名路由 /blueprint 共用。
func (h *BlueprintHandler) put(w http.ResponseWriter, r *http.Request) {
	courseID := r.PathValue("courseId")
	if _, ok := h.courseStore.Get(courseID); !ok {
		http.Error(w, `{"error":"course not found"}`, http.StatusNotFound)
		return
	}
	if !requireIfMatch(w, r, h.store.ETag()) {
		return
	}
	var bp domain.Blueprint
	if err := json.NewDecoder(r.Body).Decode(&bp); err != nil {
		http.Error(w, `{"error":"invalid request body"}`, http.StatusBadRequest)
		return
	}
	if msg := h.validate(&bp, courseID); msg != "" {
		http.Error(w, `{"error":"`+msg+`"}`, http.StatusBadRequest)
		return
	}
	bp.ID = courseID
	if _, ok := h.store.Get(courseID); ok {
		updated, ok := h.store.Update(&bp)
		if !ok {
			http.Error(w, `{"error":"blueprint not found"}`, http.StatusNotFound)
			return
		}
		setETag(w, h.store.ETag())
		writeJSON(w, http.StatusOK, updated)
		return
	}
	created := h.store.Create(&bp)
	if created == nil {
		http.Error(w, `{"error":"store unavailable"}`, http.StatusInternalServerError)
		return
	}
	h.store.SetID(created, courseID)
	setETag(w, h.store.ETag())
	writeJSON(w, http.StatusCreated, created)
}

// GetOutline GET /courses/{courseId}/outline：课程大纲（与 /blueprint 同存储、同响应；新名不加 Deprecation 头）。
func (h *BlueprintHandler) GetOutline(w http.ResponseWriter, r *http.Request) { h.get(w, r) }

// PutOutline PUT /courses/{courseId}/outline：更新课程大纲（与 /blueprint 同存储；新名不加 Deprecation 头）。
func (h *BlueprintHandler) PutOutline(w http.ResponseWriter, r *http.Request) { h.put(w, r) }

// validate 校验蓝图引用的课时存在且属于本课程。
func (h *BlueprintHandler) validate(bp *domain.Blueprint, courseID string) string {
	for _, ch := range bp.Chapters {
		for _, lessonID := range ch.Lessons {
			l, ok := h.lessonStore.Get(lessonID)
			if !ok {
				return "lesson not found: " + lessonID
			}
			if l.CourseID != courseID {
				return "lesson not in course: " + lessonID
			}
		}
	}
	return ""
}
