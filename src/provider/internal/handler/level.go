package handler

import (
	"encoding/json"
	"log"
	"net/http"

	"github.com/quanttide/qtcloud-course-provider/internal/domain"
)

// LevelHandler 提供学年字典的读写：/levels。
// 读公开；写入面经 role=admin 守卫（路由层）。护栏：key 唯一且不可改；
// 被课程引用的字典项不能删除或停用（拒绝时返回引用课程）。
type LevelHandler struct {
	store       LevelStorer
	courseStore CourseStorer
}

func NewLevelHandler(s LevelStorer, cs CourseStorer) *LevelHandler {
	return &LevelHandler{store: s, courseStore: cs}
}

// List GET /levels：学年字典，按 sortOrder 升序（含停用项，启用状态见 enabled）。
func (h *LevelHandler) List(w http.ResponseWriter, r *http.Request) {
	setETag(w, h.store.ETag())
	writeJSON(w, http.StatusOK, sortedBySortOrder(h.store.List()))
}

// Get GET /levels/{id}：id 即字典 key。
func (h *LevelHandler) Get(w http.ResponseWriter, r *http.Request) {
	lv, ok := h.store.Get(r.PathValue("id"))
	if !ok {
		writeJSON(w, http.StatusNotFound, map[string]string{"error": "level not found"})
		return
	}
	setETag(w, h.store.ETag())
	writeJSON(w, http.StatusOK, lv)
}

// Create POST /levels：新建字典项。key 必填且唯一；sortOrder 缺省排末尾；enabled 缺省 true。
func (h *LevelHandler) Create(w http.ResponseWriter, r *http.Request) {
	var lv domain.Level
	if err := json.NewDecoder(r.Body).Decode(&lv); err != nil {
		h.audit(r, "create", "", "失败: 请求体非法")
		writeJSON(w, http.StatusBadRequest, map[string]string{"error": "invalid request body"})
		return
	}
	if lv.Key == "" {
		h.audit(r, "create", "", "失败: key 缺失")
		writeJSON(w, http.StatusBadRequest, map[string]string{"error": "key is required"})
		return
	}
	if _, ok := h.store.Get(lv.Key); ok {
		h.audit(r, "create", lv.Key, "失败: key 已存在")
		writeJSON(w, http.StatusConflict, map[string]string{"error": "key already exists"})
		return
	}
	if lv.SortOrder <= 0 {
		lv.SortOrder = h.nextSortOrder()
	}
	enabled := lv.EnabledValue()
	lv.Enabled = &enabled
	created := h.store.CreateLevel(&lv)
	if created == nil {
		h.audit(r, "create", lv.Key, "失败: 保存失败")
		writeJSON(w, http.StatusInternalServerError, map[string]string{"error": "level not saved"})
		return
	}
	h.audit(r, "create", lv.Key, "成功")
	setETag(w, h.store.ETag())
	writeJSON(w, http.StatusCreated, created)
}

// Update PUT /levels/{id}：更新字典项。key 不可改；停用被课程引用时拒绝。
func (h *LevelHandler) Update(w http.ResponseWriter, r *http.Request) {
	id := r.PathValue("id")
	if !requireIfMatch(w, r, h.store.ETag()) {
		h.audit(r, "update", id, "失败: etag mismatch")
		return
	}
	existing, ok := h.store.Get(id)
	if !ok {
		h.audit(r, "update", id, "失败: not found")
		writeJSON(w, http.StatusNotFound, map[string]string{"error": "level not found"})
		return
	}
	var lv domain.Level
	if err := json.NewDecoder(r.Body).Decode(&lv); err != nil {
		h.audit(r, "update", id, "失败: 请求体非法")
		writeJSON(w, http.StatusBadRequest, map[string]string{"error": "invalid request body"})
		return
	}
	if lv.Key != "" && lv.Key != existing.Key {
		h.audit(r, "update", id, "失败: key 不可改")
		writeJSON(w, http.StatusBadRequest, map[string]string{"error": "key is immutable"})
		return
	}
	lv.Key = existing.Key
	if lv.SortOrder <= 0 {
		lv.SortOrder = existing.SortOrder
	}
	if lv.Enabled == nil {
		enabled := existing.EnabledValue()
		lv.Enabled = &enabled
	} else if existing.EnabledValue() && !*lv.Enabled {
		if refs := h.referencingCourses(existing.Key); len(refs) > 0 {
			h.audit(r, "update", id, "失败: 被课程引用")
			writeJSON(w, http.StatusConflict, map[string]any{
				"error":   "level is referenced by courses",
				"courses": refs,
			})
			return
		}
	}
	lv.ID = id
	updated, ok := h.store.Update(&lv)
	if !ok {
		h.audit(r, "update", id, "失败: not found")
		writeJSON(w, http.StatusNotFound, map[string]string{"error": "level not found"})
		return
	}
	h.audit(r, "update", id, "成功")
	setETag(w, h.store.ETag())
	writeJSON(w, http.StatusOK, updated)
}

// Delete DELETE /levels/{id}：被课程引用时拒绝并返回引用课程。
func (h *LevelHandler) Delete(w http.ResponseWriter, r *http.Request) {
	id := r.PathValue("id")
	existing, ok := h.store.Get(id)
	if !ok {
		h.audit(r, "delete", id, "失败: not found")
		writeJSON(w, http.StatusNotFound, map[string]string{"error": "level not found"})
		return
	}
	if refs := h.referencingCourses(existing.Key); len(refs) > 0 {
		h.audit(r, "delete", id, "失败: 被课程引用")
		writeJSON(w, http.StatusConflict, map[string]any{
			"error":   "level is referenced by courses",
			"courses": refs,
		})
		return
	}
	if !h.store.Delete(id) {
		h.audit(r, "delete", id, "失败: not found")
		writeJSON(w, http.StatusNotFound, map[string]string{"error": "level not found"})
		return
	}
	h.audit(r, "delete", id, "成功")
	setETag(w, h.store.ETag())
	w.WriteHeader(http.StatusNoContent)
}

// nextSortOrder 返回下一个排序号（当前最大值 + 1）。
func (h *LevelHandler) nextSortOrder() int {
	max := 0
	for _, lv := range h.store.List() {
		if lv.SortOrder > max {
			max = lv.SortOrder
		}
	}
	return max + 1
}

// referencingCourses 返回 level 为 key 的课程 ID（按 ID 升序）。
func (h *LevelHandler) referencingCourses(key string) []string {
	if h.courseStore == nil {
		return nil
	}
	var refs []string
	for _, c := range sortedByID(h.courseStore.List()) {
		if c.Level == key {
			refs = append(refs, c.ID)
		}
	}
	return refs
}

// audit 审计日志（当前阶段：标准日志输出，对齐 qtcloud-product 等 provider 的约定；
// 团队版/合规要求时再落独立审计存储）。
func (h *LevelHandler) audit(r *http.Request, action, id, result string) {
	log.Printf("audit method=%s action=%s id=%s result=%s remote=%s", r.Method, action, id, result, r.RemoteAddr)
}
