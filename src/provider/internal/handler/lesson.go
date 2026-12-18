package handler

import (
	"encoding/json"
	"net/http"

	"github.com/quanttide/qtcloud-course-provider/internal/domain"
)

// LessonHandler 提供 Lesson 的 CRUD：全局接口 + 课程子资源接口。
type LessonHandler struct {
	store          LessonStorer
	courseStore    CourseStorer
	sceneStore     SceneStorer
	criterionStore CriterionStorer
}

func NewLessonHandler(s LessonStorer, cs CourseStorer, ss SceneStorer, crs CriterionStorer) *LessonHandler {
	return &LessonHandler{store: s, courseStore: cs, sceneStore: ss, criterionStore: crs}
}

// List GET /lessons：全部课时，按 ID 升序（建课时顺序）。
func (h *LessonHandler) List(w http.ResponseWriter, r *http.Request) {
	setETag(w, h.store.ETag())
	writeJSON(w, http.StatusOK, sortedByID(h.store.List()))
}

// Get GET /lessons/{id}
func (h *LessonHandler) Get(w http.ResponseWriter, r *http.Request) {
	l, ok := h.store.Get(r.PathValue("id"))
	if !ok {
		http.Error(w, `{"error":"not found"}`, http.StatusNotFound)
		return
	}
	setETag(w, h.store.ETag())
	writeJSON(w, http.StatusOK, l)
}

// Update PUT /lessons/{id}
func (h *LessonHandler) Update(w http.ResponseWriter, r *http.Request) {
	id := r.PathValue("id")
	if !requireIfMatch(w, r, h.store.ETag()) {
		return
	}
	var l domain.Lesson
	if err := json.NewDecoder(r.Body).Decode(&l); err != nil {
		http.Error(w, `{"error":"invalid request body"}`, http.StatusBadRequest)
		return
	}
	existing, ok := h.store.Get(id)
	if !ok {
		http.Error(w, `{"error":"not found"}`, http.StatusNotFound)
		return
	}
	if l.CourseID == "" {
		l.CourseID = existing.CourseID
	}
	if l.Status == "" {
		l.Status = existing.Status
	}
	if l.Status == "" {
		l.Status = domain.LessonStatusDraft
	}
	if msg := h.validateLesson(&l); msg != "" {
		http.Error(w, `{"error":"`+msg+`"}`, http.StatusBadRequest)
		return
	}
	// 改名时不能与别的课时重名；标题不变时自己不算冲突（否则更新自己的标题必然 409）
	if h.store.NameExists(l.Title, func(x *domain.Lesson) string {
		if x.ID == id {
			return ""
		}
		return x.Title
	}) {
		http.Error(w, `{"error":"name already exists"}`, http.StatusConflict)
		return
	}
	l.ID = id
	updated, ok := h.store.Update(&l)
	if !ok {
		http.Error(w, `{"error":"not found"}`, http.StatusNotFound)
		return
	}
	setETag(w, h.store.ETag())
	writeJSON(w, http.StatusOK, updated)
}

// Delete DELETE /lessons/{id}：课时与其下场景、验收标准一并删除（整体回滚）。
func (h *LessonHandler) Delete(w http.ResponseWriter, r *http.Request) {
	id := r.PathValue("id")
	if _, ok := h.store.Get(id); !ok {
		http.Error(w, `{"error":"not found"}`, http.StatusNotFound)
		return
	}
	steps := []cascadeStep{}
	if h.sceneStore != nil {
		for _, sc := range h.sceneStore.ListWhere("lessonId", id) {
			scene := sc
			steps = append(steps, cascadeStep{
				del:     func() bool { return h.sceneStore.Delete(scene.ID) },
				restore: func() { h.sceneStore.Restore(scene) },
			})
		}
	}
	if h.criterionStore != nil {
		for _, c := range h.criterionStore.ListWhere("lessonId", id) {
			cri := c
			steps = append(steps, cascadeStep{
				del:     func() bool { return h.criterionStore.Delete(cri.ID) },
				restore: func() { h.criterionStore.Restore(cri) },
			})
		}
	}
	lesson, _ := h.store.Get(id)
	steps = append(steps, cascadeStep{
		del:     func() bool { return h.store.Delete(id) },
		restore: func() { h.store.Restore(lesson) },
	})
	if !runCascade(steps) {
		http.Error(w, `{"error":"cascade delete failed"}`, http.StatusInternalServerError)
		return
	}
	setETag(w, h.store.ETag())
	w.WriteHeader(http.StatusNoContent)
}

// ListByCourse GET /courses/{courseId}/lessons：列出指定课程的课时，按 ID 升序（建课时顺序）。
func (h *LessonHandler) ListByCourse(w http.ResponseWriter, r *http.Request) {
	courseID := r.PathValue("courseId")
	setETag(w, h.store.ETag())
	writeJSON(w, http.StatusOK, sortedByID(h.store.ListWhere("courseId", courseID)))
}

// CreateByCourse POST /courses/{courseId}/lessons：在指定课程下创建课时。
func (h *LessonHandler) CreateByCourse(w http.ResponseWriter, r *http.Request) {
	courseID := r.PathValue("courseId")
	if _, ok := h.courseStore.Get(courseID); !ok {
		http.Error(w, `{"error":"course not found"}`, http.StatusNotFound)
		return
	}
	var l domain.Lesson
	if err := json.NewDecoder(r.Body).Decode(&l); err != nil {
		http.Error(w, `{"error":"invalid request body"}`, http.StatusBadRequest)
		return
	}
	l.CourseID = courseID
	if l.Status == "" {
		l.Status = domain.LessonStatusDraft
	}
	if msg := h.validateLesson(&l); msg != "" {
		http.Error(w, `{"error":"`+msg+`"}`, http.StatusBadRequest)
		return
	}
	if h.store.NameExists(l.Title, func(x *domain.Lesson) string { return x.Title }) {
		http.Error(w, `{"error":"name already exists"}`, http.StatusConflict)
		return
	}
	created := h.store.Create(&l)
	setETag(w, h.store.ETag())
	writeJSON(w, http.StatusCreated, created)
}

// Create POST /lessons：创建课时（courseId 可由请求体指定）。
func (h *LessonHandler) Create(w http.ResponseWriter, r *http.Request) {
	var l domain.Lesson
	if err := json.NewDecoder(r.Body).Decode(&l); err != nil {
		http.Error(w, `{"error":"invalid request body"}`, http.StatusBadRequest)
		return
	}
	if l.Status == "" {
		l.Status = domain.LessonStatusDraft
	}
	if msg := h.validateLesson(&l); msg != "" {
		http.Error(w, `{"error":"`+msg+`"}`, http.StatusBadRequest)
		return
	}
	if h.store.NameExists(l.Title, func(x *domain.Lesson) string { return x.Title }) {
		http.Error(w, `{"error":"name already exists"}`, http.StatusConflict)
		return
	}
	created := h.store.Create(&l)
	setETag(w, h.store.ETag())
	writeJSON(w, http.StatusCreated, created)
}

// validateLesson 校验必填字段与所属课程外键：courseId 非空且课程存在。
func (h *LessonHandler) validateLesson(l *domain.Lesson) string {
	if l.Title == "" {
		return "title is required"
	}
	if l.CourseID == "" {
		return "courseId is required"
	}
	if _, ok := h.courseStore.Get(l.CourseID); !ok {
		return "course not found"
	}
	if l.Status != domain.LessonStatusDraft && l.Status != domain.LessonStatusPublished {
		return "status must be draft or published"
	}
	return ""
}
