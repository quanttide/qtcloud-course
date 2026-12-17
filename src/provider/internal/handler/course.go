package handler

import (
	"net/http"

	"github.com/quanttide/qtcloud-course-provider/internal/domain"
)

// CourseHandler 提供 Course 的标准 CRUD，删除时级联删掉其下的课时、场景与验收标准。
type CourseHandler struct {
	store    CourseStorer
	lessons  LessonStorer
	scenes   SceneStorer
	criteria CriterionStorer
	crud     *CRUDHandler[domain.Course]
}

// NewCourseHandler 创建 Course handler（带级联依赖）。
func NewCourseHandler(s CourseStorer, ls LessonStorer, ss SceneStorer, cs CriterionStorer) *CourseHandler {
	return &CourseHandler{
		store:    s,
		lessons:  ls,
		scenes:   ss,
		criteria: cs,
		crud: NewCRUDHandler(
			s,
			func(c *domain.Course) string {
				if c.Name == "" {
					return "name is required"
				}
				return ""
			},
			func(c *domain.Course, id string) { c.ID = id },
		).WithNameCheck(
			func(name string) string {
				if s.NameExists(name, func(c *domain.Course) string { return c.Name }) {
					return "name already exists"
				}
				return ""
			},
			func(c *domain.Course) string { return c.Name },
		),
	}
}

// List GET /courses
func (h *CourseHandler) List(w http.ResponseWriter, r *http.Request) { h.crud.List(w, r) }

// Create POST /courses
func (h *CourseHandler) Create(w http.ResponseWriter, r *http.Request) { h.crud.Create(w, r) }

// Get GET /courses/{id}
func (h *CourseHandler) Get(w http.ResponseWriter, r *http.Request) { h.crud.Get(w, r) }

// Update PUT /courses/{id}
func (h *CourseHandler) Update(w http.ResponseWriter, r *http.Request) { h.crud.Update(w, r) }

// Delete DELETE /courses/{id}：课程与其下全部课时、场景、验收标准一并删除（整体回滚）。
func (h *CourseHandler) Delete(w http.ResponseWriter, r *http.Request) {
	id := r.PathValue("id")
	if _, ok := h.store.Get(id); !ok {
		http.Error(w, `{"error":"not found"}`, http.StatusNotFound)
		return
	}
	steps := []cascadeStep{}
	for _, l := range h.lessons.ListWhere("courseId", id) {
		lesson := l
		for _, sc := range h.scenes.ListWhere("lessonId", lesson.ID) {
			scene := sc
			steps = append(steps, cascadeStep{
				del:     func() bool { return h.scenes.Delete(scene.ID) },
				restore: func() { h.scenes.Restore(scene) },
			})
		}
		for _, c := range h.criteria.ListWhere("lessonId", lesson.ID) {
			cri := c
			steps = append(steps, cascadeStep{
				del:     func() bool { return h.criteria.Delete(cri.ID) },
				restore: func() { h.criteria.Restore(cri) },
			})
		}
		steps = append(steps, cascadeStep{
			del:     func() bool { return h.lessons.Delete(lesson.ID) },
			restore: func() { h.lessons.Restore(lesson) },
		})
	}
	course, _ := h.store.Get(id)
	steps = append(steps, cascadeStep{
		del:     func() bool { return h.store.Delete(id) },
		restore: func() { h.store.Restore(course) },
	})
	if !runCascade(steps) {
		http.Error(w, `{"error":"cascade delete failed"}`, http.StatusInternalServerError)
		return
	}
	setETag(w, h.store.ETag())
	w.WriteHeader(http.StatusNoContent)
}
