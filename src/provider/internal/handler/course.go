package handler

import (
	"errors"
	"net/http"

	"github.com/quanttide/qtcloud-course-provider/internal/domain"
	"github.com/quanttide/quanttide-core-toolkit/packages/go/pkg/crud"
	"github.com/quanttide/quanttide-core-toolkit/packages/go/pkg/httpx"
	corestorage "github.com/quanttide/quanttide-core-toolkit/packages/go/pkg/storage"
)

var errNameExists = errors.New("name already exists")

// CourseHandler 提供 Course 的标准 CRUD，删除时级联删掉其下的课时、场景与验收标准。
type CourseHandler struct {
	store    CourseStorer
	lessons  LessonStorer
	scenes   SceneStorer
	criteria CriterionStorer
	crud     *crud.Handler[domain.Course]
}

// NewCourseHandler 创建 Course handler（带级联依赖）。
func NewCourseHandler(s CourseStorer, ls LessonStorer, ss SceneStorer, cs CriterionStorer) *CourseHandler {
	return &CourseHandler{
		store:    s,
		lessons:  ls,
		scenes:   ss,
		criteria: cs,
		crud: crud.NewHandler[domain.Course](courseRepo{s: s}, crud.Options[domain.Course]{
			Envelope: httpx.Flat,
			Validate: func(c *domain.Course) error {
				if c.Name == "" {
					return errors.New("name is required")
				}
				return nil
			},
			ETag:   func() string { return s.ETag() },
			Mapper: errorMapperFunc(courseHTTPError),
		}),
	}
}

type errorMapperFunc func(error) (int, string, string)

func (f errorMapperFunc) Map(err error) (int, string, string) { return f(err) }

// courseHTTPError 把仓储/校验错误映射成课程接口既有口径（扁平 {"error":"<msg>"}）。
func courseHTTPError(err error) (int, string, string) {
	var ve *crud.ValidationError
	switch {
	case errors.Is(err, corestorage.ErrNotFound):
		return http.StatusNotFound, "not found", "not found"
	case errors.Is(err, errNameExists):
		return http.StatusConflict, "name already exists", "name already exists"
	case errors.Is(err, crud.ErrInvalidBody):
		return http.StatusBadRequest, "invalid request body", "invalid request body"
	case errors.Is(err, crud.ErrPreconditionFailed):
		return http.StatusPreconditionFailed, "etag mismatch", "etag mismatch"
	case errors.As(err, &ve):
		return http.StatusBadRequest, ve.Msg, ve.Msg
	default:
		return http.StatusInternalServerError, err.Error(), err.Error()
	}
}

// courseRepo 把 CourseStorer 适配成 core crud 所需的 repo.Repository。
type courseRepo struct {
	s CourseStorer
}

func (r courseRepo) List() ([]*domain.Course, error) {
	return r.s.List(), nil
}

func (r courseRepo) Get(id string) (*domain.Course, error) {
	c, ok := r.s.Get(id)
	if !ok {
		return nil, corestorage.ErrNotFound
	}
	return c, nil
}

func (r courseRepo) Create(c *domain.Course) (*domain.Course, error) {
	if r.s.NameExists(c.Name, func(x *domain.Course) string { return x.Name }) {
		return nil, errNameExists
	}
	created := r.s.Create(c)
	if created == nil {
		return nil, errors.New("course not saved")
	}
	return created, nil
}

func (r courseRepo) Update(id string, c *domain.Course) (*domain.Course, error) {
	c.ID = id
	updated, ok := r.s.Update(c)
	if !ok {
		return nil, corestorage.ErrNotFound
	}
	return updated, nil
}

func (r courseRepo) Delete(id string) error {
	if !r.s.Delete(id) {
		return corestorage.ErrNotFound
	}
	return nil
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
