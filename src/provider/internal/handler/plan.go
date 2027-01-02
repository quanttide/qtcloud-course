package handler

import (
	"encoding/json"
	"fmt"
	"net/http"

	"github.com/quanttide/qtcloud-course-provider/internal/compose"
	"github.com/quanttide/qtcloud-course-provider/internal/domain"
)

// PlanHandler 提供教案（原计划 Plan，新名 LessonPlan：大纲与案例填空组装出的正式文本）的组装与取回。
// 教案是派生物，不反写大纲；大纲或案例改了就重生成。
type PlanHandler struct {
	plans      PlanStorer
	courses    CourseStorer
	lessons    LessonStorer
	blueprints BlueprintStorer
	examples   ExampleStorer
	composer   *compose.Composer
}

// NewPlanHandler 创建计划 handler。
func NewPlanHandler(plans PlanStorer, courses CourseStorer, lessons LessonStorer, blueprints BlueprintStorer, examples ExampleStorer, composer *compose.Composer) *PlanHandler {
	return &PlanHandler{
		plans:      plans,
		courses:    courses,
		lessons:    lessons,
		blueprints: blueprints,
		examples:   examples,
		composer:   composer,
	}
}

// Prompt GET /courses/{courseId}/prompt/{example}/{lessonId}：组装提示词预览，不调用大模型、不花钱。
func (h *PlanHandler) Prompt(w http.ResponseWriter, r *http.Request) {
	courseID := r.PathValue("courseId")
	if _, ok := h.courses.Get(courseID); !ok {
		http.Error(w, `{"error":"course not found"}`, http.StatusNotFound)
		return
	}
	lesson, ok := h.lessons.Get(r.PathValue("lessonId"))
	if !ok || lesson.CourseID != courseID {
		http.Error(w, `{"error":"lesson not found"}`, http.StatusNotFound)
		return
	}
	if lesson.Blueprint == nil {
		http.Error(w, `{"error":"lesson blueprint missing"}`, http.StatusBadRequest)
		return
	}
	example, ok := h.examples.Get(exampleKey(courseID, r.PathValue("example")))
	if !ok {
		http.Error(w, `{"error":"example not found"}`, http.StatusNotFound)
		return
	}
	writeJSON(w, http.StatusOK, map[string]string{
		"system": compose.SystemPrompt,
		"user":   h.composer.Prompt(lesson, example, example.Lessons[lesson.ID]),
	})
}

// Create POST /courses/{courseId}/plans：生成计划。
// 请求体指定 example 与 scope（章名、课时 ID 或 all）；同键已有计划则覆盖重生成。
func (h *PlanHandler) Create(w http.ResponseWriter, r *http.Request) {
	courseID := r.PathValue("courseId")
	if _, ok := h.courses.Get(courseID); !ok {
		http.Error(w, `{"error":"course not found"}`, http.StatusNotFound)
		return
	}
	var req struct {
		Example string `json:"example"`
		Scope   string `json:"scope"`
	}
	if err := json.NewDecoder(r.Body).Decode(&req); err != nil {
		http.Error(w, `{"error":"invalid request body"}`, http.StatusBadRequest)
		return
	}
	if req.Example == "" {
		http.Error(w, `{"error":"example is required"}`, http.StatusBadRequest)
		return
	}
	if req.Scope == "" {
		http.Error(w, `{"error":"scope is required"}`, http.StatusBadRequest)
		return
	}
	example, ok := h.examples.Get(exampleKey(courseID, req.Example))
	if !ok {
		http.Error(w, `{"error":"example not found"}`, http.StatusBadRequest)
		return
	}
	bp, ok := h.blueprints.Get(courseID)
	if !ok {
		http.Error(w, `{"error":"blueprint not found"}`, http.StatusNotFound)
		return
	}
	lessonIDs, err := resolveScope(bp, req.Scope)
	if err != nil {
		http.Error(w, `{"error":"`+err.Error()+`"}`, http.StatusBadRequest)
		return
	}
	results := make([]*domain.LessonPlanLesson, 0, len(lessonIDs))
	for _, lessonID := range lessonIDs {
		lesson, ok := h.lessons.Get(lessonID)
		if !ok {
			http.Error(w, `{"error":"lesson not found: `+lessonID+`"}`, http.StatusBadRequest)
			return
		}
		if lesson.Blueprint == nil || len(lesson.Blueprint.Scenes) == 0 || len(lesson.Blueprint.Criteria) == 0 {
			http.Error(w, `{"error":"lesson blueprint missing: `+lessonID+`"}`, http.StatusBadRequest)
			return
		}
		result, err := h.composer.Compose(lesson, example, example.Lessons[lesson.ID])
		if err != nil {
			writeJSON(w, http.StatusBadGateway, map[string]string{"error": err.Error()})
			return
		}
		results = append(results, result)
	}
	plan := &domain.LessonPlan{
		ID:       planKey(courseID, req.Example, req.Scope),
		CourseID: courseID,
		Example:  req.Example,
		Scope:    req.Scope,
		Lessons:  results,
	}
	if _, ok := h.plans.Get(plan.ID); ok {
		updated, ok := h.plans.Update(plan)
		if !ok {
			http.Error(w, `{"error":"plan not found"}`, http.StatusNotFound)
			return
		}
		setETag(w, h.plans.ETag())
		writeJSON(w, http.StatusOK, updated)
		return
	}
	created := h.plans.Create(plan)
	if created == nil {
		http.Error(w, `{"error":"store unavailable"}`, http.StatusInternalServerError)
		return
	}
	h.plans.SetID(created, plan.ID)
	setETag(w, h.plans.ETag())
	writeJSON(w, http.StatusCreated, created)
}

// List GET /courses/{courseId}/plans：计划取回，可按 example 与 scope 过滤。
func (h *PlanHandler) List(w http.ResponseWriter, r *http.Request) {
	courseID := r.PathValue("courseId")
	example := r.URL.Query().Get("example")
	scope := r.URL.Query().Get("scope")
	all := h.plans.ListWhere("courseId", courseID)
	filtered := make([]*domain.Plan, 0, len(all))
	for _, p := range all {
		if example != "" && p.Example != example {
			continue
		}
		if scope != "" && p.Scope != scope {
			continue
		}
		filtered = append(filtered, p)
	}
	setETag(w, h.plans.ETag())
	writeJSON(w, http.StatusOK, sortedByID(filtered))
}

// resolveScope 把 scope 解析成课时 ID 列表：all / 章名 / 课时 ID。
func resolveScope(bp *domain.Blueprint, scope string) ([]string, error) {
	if scope == "all" {
		var out []string
		for _, ch := range bp.Chapters {
			out = append(out, ch.Lessons...)
		}
		return out, nil
	}
	for _, ch := range bp.Chapters {
		if ch.Name == scope {
			return ch.Lessons, nil
		}
	}
	for _, ch := range bp.Chapters {
		for _, lessonID := range ch.Lessons {
			if lessonID == scope {
				return []string{lessonID}, nil
			}
		}
	}
	return nil, fmt.Errorf("invalid scope: %s", scope)
}

// planKey 是计划实体的存储主键：courseId:example:scope。
func planKey(courseID, example, scope string) string {
	return courseID + ":" + example + ":" + scope
}

// —— 教案 LessonPlan（Plan 新名；与 /plans 同存储、同响应）——

// ListLessonPlans GET /courses/{courseId}/lesson-plans（与 /plans 同存储）。
func (h *PlanHandler) ListLessonPlans(w http.ResponseWriter, r *http.Request) { h.List(w, r) }

// CreateLessonPlan POST /courses/{courseId}/lesson-plans（与 /plans 同存储）。
// 请求体与响应不变（example / scope），条数守恒 checks 沿用。
func (h *PlanHandler) CreateLessonPlan(w http.ResponseWriter, r *http.Request) { h.Create(w, r) }
