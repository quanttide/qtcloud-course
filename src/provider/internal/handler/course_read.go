// 课程资源读入口：返回内容实体本身，不做任何前端视图适配。
// 展示层组装（目录卡片、播放器 segments 等）属应用侧职责（见 qtclass src/provider）。

package handler

import (
	"net/http"
)

// CourseReadHandler 提供课程的读入口（与写操作同一路由面）。
type CourseReadHandler struct {
	courseStore CourseStorer
}

func NewCourseReadHandler(cs CourseStorer) *CourseReadHandler {
	return &CourseReadHandler{courseStore: cs}
}

// List GET /courses：全部课程实体，按 ID 升序（ID 是自增序号，建课顺序即列表顺序；
// 固定 slug ID 的课程按字典序）。
func (h *CourseReadHandler) List(w http.ResponseWriter, r *http.Request) {
	setETag(w, h.courseStore.ETag())
	writeJSON(w, http.StatusOK, sortedByID(normalizeCourseCopies(h.courseStore.List())))
}

// Get GET /courses/{id}：单课详情（原始实体）。
func (h *CourseReadHandler) Get(w http.ResponseWriter, r *http.Request) {
	id := r.PathValue("id")
	course, ok := h.courseStore.Get(id)
	if !ok {
		http.Error(w, `{"error":"course not found"}`, http.StatusNotFound)
		return
	}
	setETag(w, h.courseStore.ETag())
	writeJSON(w, http.StatusOK, normalizeCourseCopy(course))
}
