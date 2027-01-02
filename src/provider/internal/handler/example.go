package handler

import (
	"encoding/json"
	"net/http"

	"github.com/quanttide/qtcloud-course-provider/internal/domain"
)

// ExampleHandler 提供案例版本（原例子 Example，新名 Case；教案输入的读写）。
// 案例按课程、按版本归档，换案例只改这一层；它不是顶层概念，只作为教案输入存在。
type ExampleHandler struct {
	store       ExampleStorer
	courseStore CourseStorer
}

// NewExampleHandler 创建例子 handler。
func NewExampleHandler(s ExampleStorer, cs CourseStorer) *ExampleHandler {
	return &ExampleHandler{store: s, courseStore: cs}
}

// List GET /courses/{courseId}/examples：例子版本清单（旧名路由，响应带 Deprecation 头）。
func (h *ExampleHandler) List(w http.ResponseWriter, r *http.Request) {
	markDeprecated(w)
	h.list(w, r)
}

// list 是案例版本清单读取核心：新名 /cases 与旧名 /examples 共用。
func (h *ExampleHandler) list(w http.ResponseWriter, r *http.Request) {
	courseID := r.PathValue("courseId")
	setETag(w, h.store.ETag())
	writeJSON(w, http.StatusOK, sortedByID(h.store.ListWhere("courseId", courseID)))
}

// Get GET /courses/{courseId}/examples/{version}：单个例子版本的填空（旧名路由，响应带 Deprecation 头）。
func (h *ExampleHandler) Get(w http.ResponseWriter, r *http.Request) {
	markDeprecated(w)
	h.get(w, r)
}

// get 是案例版本读取核心：新名 /cases/{version} 与旧名 /examples/{version} 共用。
func (h *ExampleHandler) get(w http.ResponseWriter, r *http.Request) {
	ex, ok := h.store.Get(exampleKey(r.PathValue("courseId"), r.PathValue("version")))
	if !ok {
		http.Error(w, `{"error":"example not found"}`, http.StatusNotFound)
		return
	}
	setETag(w, h.store.ETag())
	writeJSON(w, http.StatusOK, ex)
}

// Put PUT /courses/{courseId}/examples/{version}：写入例子版本（不存在则创建；旧名路由，响应带 Deprecation 头）。
func (h *ExampleHandler) Put(w http.ResponseWriter, r *http.Request) {
	markDeprecated(w)
	h.put(w, r)
}

// put 是案例版本写入核心：新名 /cases/{version} 与旧名 /examples/{version} 共用。
func (h *ExampleHandler) put(w http.ResponseWriter, r *http.Request) {
	courseID, version := r.PathValue("courseId"), r.PathValue("version")
	if _, ok := h.courseStore.Get(courseID); !ok {
		http.Error(w, `{"error":"course not found"}`, http.StatusNotFound)
		return
	}
	if version == "" {
		http.Error(w, `{"error":"version is required"}`, http.StatusBadRequest)
		return
	}
	if !requireIfMatch(w, r, h.store.ETag()) {
		return
	}
	var ex domain.Case
	if err := json.NewDecoder(r.Body).Decode(&ex); err != nil {
		http.Error(w, `{"error":"invalid request body"}`, http.StatusBadRequest)
		return
	}
	ex.ID = exampleKey(courseID, version)
	ex.CourseID = courseID
	ex.Version = version
	if _, ok := h.store.Get(ex.ID); ok {
		updated, ok := h.store.Update(&ex)
		if !ok {
			http.Error(w, `{"error":"example not found"}`, http.StatusNotFound)
			return
		}
		setETag(w, h.store.ETag())
		writeJSON(w, http.StatusOK, updated)
		return
	}
	created := h.store.Create(&ex)
	if created == nil {
		http.Error(w, `{"error":"store unavailable"}`, http.StatusInternalServerError)
		return
	}
	h.store.SetID(created, ex.ID)
	setETag(w, h.store.ETag())
	writeJSON(w, http.StatusCreated, created)
}

// exampleKey 是例子实体的存储主键：courseId:version。
func exampleKey(courseID, version string) string {
	return courseID + ":" + version
}

// —— 案例 Case（Example 新名；与 /examples 同存储、同响应）——

// ListCases GET /courses/{courseId}/cases（与 /examples 同存储；新名不加 Deprecation 头）。
func (h *ExampleHandler) ListCases(w http.ResponseWriter, r *http.Request) { h.list(w, r) }

// GetCase GET /courses/{courseId}/cases/{version}（与 /examples/{version} 同存储；新名不加 Deprecation 头）。
func (h *ExampleHandler) GetCase(w http.ResponseWriter, r *http.Request) { h.get(w, r) }

// PutCase PUT /courses/{courseId}/cases/{version}（与 /examples/{version} 同存储；新名不加 Deprecation 头）。
func (h *ExampleHandler) PutCase(w http.ResponseWriter, r *http.Request) { h.put(w, r) }
