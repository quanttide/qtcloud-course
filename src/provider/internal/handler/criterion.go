// CriterionHandler 提供 Criterion（验收标准）的 CRUD，作为课时的子资源。
// criteria 是跨领域对接的原子单元：id/title 学习云直连，description 注册时快照归档（见 qtclass docs/dev-guide/provider.md）。

package handler

import (
	"encoding/json"
	"io"
	"net/http"

	"github.com/quanttide/qtcloud-course-provider/internal/domain"
)

type CriterionHandler struct {
	store       CriterionStorer
	lessonStore LessonStorer
	sceneStore  SceneStorer
}

func NewCriterionHandler(s CriterionStorer, ls LessonStorer, scs SceneStorer) *CriterionHandler {
	return &CriterionHandler{store: s, lessonStore: ls, sceneStore: scs}
}

func validateCri(c *domain.Criterion) string {
	if c.Title == "" || c.Description == "" {
		return "title and description are required"
	}
	return ""
}

// ListAll 全局列表（旧名路由 /criteria，响应带 Deprecation 头）：标准清单导出 / 快照注册管道的数据源。
// GET /criteria
func (h *CriterionHandler) ListAll(w http.ResponseWriter, r *http.Request) {
	markDeprecated(w)
	h.listAll(w, r)
}

// listAll 是全局清单读取核心：新名 /rubrics 与旧名 /criteria 共用。
func (h *CriterionHandler) listAll(w http.ResponseWriter, r *http.Request) {
	setETag(w, h.store.ETag())
	writeJSON(w, http.StatusOK, normalizeCriterionCopies(h.store.List()))
}

// ListByLesson 列出指定课时的所有验收标准（旧名路由，响应带 Deprecation 头）。
// GET /lessons/{lessonId}/criteria
func (h *CriterionHandler) ListByLesson(w http.ResponseWriter, r *http.Request) {
	markDeprecated(w)
	h.listByLesson(w, r)
}

// listByLesson 是课时验收标准清单读取核心：新名 /rubrics 与旧名 /criteria 共用。
func (h *CriterionHandler) listByLesson(w http.ResponseWriter, r *http.Request) {
	lessonID := r.PathValue("lessonId")
	if _, ok := h.lessonStore.Get(lessonID); !ok {
		http.Error(w, `{"error":"lesson not found"}`, http.StatusNotFound)
		return
	}
	out := h.store.ListWhere("lessonId", lessonID)
	if out == nil {
		out = []*domain.Criterion{}
	}
	setETag(w, h.store.ETag())
	writeJSON(w, http.StatusOK, normalizeCriterionCopies(out))
}

// CreateByLesson 在指定课时下创建验收标准（旧名路由，响应带 Deprecation 头）。title 全局唯一。
// POST /lessons/{lessonId}/criteria
func (h *CriterionHandler) CreateByLesson(w http.ResponseWriter, r *http.Request) {
	markDeprecated(w)
	h.createByLesson(w, r)
}

// createByLesson 是课时验收标准创建核心：新名 /rubrics 与旧名 /criteria 共用。
func (h *CriterionHandler) createByLesson(w http.ResponseWriter, r *http.Request) {
	lessonID := r.PathValue("lessonId")
	if _, ok := h.lessonStore.Get(lessonID); !ok {
		http.Error(w, `{"error":"lesson not found"}`, http.StatusNotFound)
		return
	}
	h.create(w, r, lessonID, "")
}

// ListByScene 列出指定场景的验收标准（场景级；旧名路由，响应带 Deprecation 头）。
// GET /scenes/{sceneId}/criteria
func (h *CriterionHandler) ListByScene(w http.ResponseWriter, r *http.Request) {
	markDeprecated(w)
	h.listByScene(w, r)
}

// listByScene 是场景级验收标准清单读取核心：旧名路由 /scenes/{id}/criteria 专用。
func (h *CriterionHandler) listByScene(w http.ResponseWriter, r *http.Request) {
	sceneID := r.PathValue("sceneId")
	setETag(w, h.store.ETag())
	writeJSON(w, http.StatusOK, normalizeCriterionCopies(h.store.ListWhere("sceneId", sceneID)))
}

// CreateByScene 在指定场景下创建验收标准（场景级；旧名路由，响应带 Deprecation 头）：自动回填所属课时。
// POST /scenes/{sceneId}/criteria
func (h *CriterionHandler) CreateByScene(w http.ResponseWriter, r *http.Request) {
	markDeprecated(w)
	h.createByScene(w, r)
}

// createByScene 是场景级验收标准创建核心：旧名路由 /scenes/{id}/criteria 专用。
func (h *CriterionHandler) createByScene(w http.ResponseWriter, r *http.Request) {
	sceneID := r.PathValue("sceneId")
	sc, ok := h.sceneStore.Get(sceneID)
	if !ok {
		http.Error(w, `{"error":"scene not found"}`, http.StatusNotFound)
		return
	}
	h.create(w, r, sc.LessonID, sc.ID)
}

// create 公共创建逻辑：校验字段 + title 唯一，归入 lesson/scene 归属后写入。
func (h *CriterionHandler) create(w http.ResponseWriter, r *http.Request, lessonID, sceneID string) {
	var c domain.Criterion
	if err := json.NewDecoder(r.Body).Decode(&c); err != nil {
		http.Error(w, `{"error":"invalid request body"}`, http.StatusBadRequest)
		return
	}
	if msg := validateCri(&c); msg != "" {
		http.Error(w, `{"error":"`+msg+`"}`, http.StatusBadRequest)
		return
	}
	if h.store.NameExists(c.Title, func(x *domain.Criterion) string { return x.Title }) {
		http.Error(w, `{"error":"name already exists"}`, http.StatusConflict)
		return
	}
	c.LessonID = lessonID
	c.SceneID = sceneID
	domain.NormalizeCriterion(&c)
	created := h.store.Create(&c)
	// 回填场景侧的 criteria / rubricIds 引用：Criterion 指向归属，场景也要指回标准（引用两端闭合）。
	// 课时侧的验收标准按 lessonId 现查现得，不再在课时上存副本。
	if sceneID != "" {
		if scene, ok := h.sceneStore.Get(sceneID); ok {
			scene.Criteria = appendUnique(scene.Criteria, created.ID)
			scene.RubricIDs = appendUnique(scene.RubricIDs, created.ID)
			h.sceneStore.Update(scene)
		}
	}
	setETag(w, h.store.ETag())
	writeJSON(w, http.StatusCreated, created)
}

// appendUnique 追加 id（已存在则不重复），保证回填幂等。
func appendUnique(ids []string, id string) []string {
	for _, v := range ids {
		if v == id {
			return ids
		}
	}
	return append(ids, id)
}

// Get GET /criteria/{id}（旧名路由，响应带 Deprecation 头）。
func (h *CriterionHandler) Get(w http.ResponseWriter, r *http.Request) {
	markDeprecated(w)
	h.get(w, r)
}

// get 是验收标准读取核心：新名 /rubrics/{id} 与旧名 /criteria/{id} 共用。
func (h *CriterionHandler) get(w http.ResponseWriter, r *http.Request) {
	id := r.PathValue("id")
	c, ok := h.store.Get(id)
	if !ok {
		http.Error(w, `{"error":"criterion not found"}`, http.StatusNotFound)
		return
	}
	setETag(w, h.store.ETag())
	writeJSON(w, http.StatusOK, normalizeCriterionCopy(c))
}

// Update PUT /criteria/{id}（旧名路由，响应带 Deprecation 头）。
func (h *CriterionHandler) Update(w http.ResponseWriter, r *http.Request) {
	markDeprecated(w)
	h.update(w, r)
}

// update 是验收标准更新核心：新名 /rubrics/{id} 与旧名 /criteria/{id} 共用。
func (h *CriterionHandler) update(w http.ResponseWriter, r *http.Request) {
	id := r.PathValue("id")
	if !requireIfMatch(w, r, h.store.ETag()) {
		return
	}
	body, err := io.ReadAll(r.Body)
	if err != nil {
		http.Error(w, `{"error":"invalid request body"}`, http.StatusBadRequest)
		return
	}
	var c domain.Criterion
	if err := json.Unmarshal(body, &c); err != nil {
		http.Error(w, `{"error":"invalid request body"}`, http.StatusBadRequest)
		return
	}
	// sceneId / sectionId 是否显式给出决定归属是否移动：给了（含空串表示移到课时级）就按新归属走，
	// 没给就沿用原归属。移动只改归属（sceneId / sectionId），不改 ID，也不动已有引用。
	var raw map[string]json.RawMessage
	_ = json.Unmarshal(body, &raw)
	_, sceneProvided := raw["sceneId"]
	_, sectionProvided := raw["sectionId"]
	existing, ok := h.store.Get(id)
	if !ok {
		http.Error(w, `{"error":"criterion not found"}`, http.StatusNotFound)
		return
	}
	if c.LessonID == "" {
		c.LessonID = existing.LessonID
	}
	switch {
	case sectionProvided:
		c.SceneID = c.SectionID
	case sceneProvided:
		c.SectionID = c.SceneID
	default:
		c.SceneID = existing.SceneID
		c.SectionID = existing.SectionID
	}
	domain.NormalizeCriterion(&c)
	if msg := validateCri(&c); msg != "" {
		http.Error(w, `{"error":"`+msg+`"}`, http.StatusBadRequest)
		return
	}
	if _, ok := h.lessonStore.Get(c.LessonID); !ok {
		http.Error(w, `{"error":"lesson not found"}`, http.StatusBadRequest)
		return
	}
	if c.SceneID != "" {
		sc, ok := h.sceneStore.Get(c.SceneID)
		if !ok || sc.LessonID != c.LessonID {
			http.Error(w, `{"error":"scene not in this lesson"}`, http.StatusBadRequest)
			return
		}
	}
	if h.store.NameExists(c.Title, func(x *domain.Criterion) string {
		if x.ID == id {
			return ""
		}
		return x.Title
	}) {
		http.Error(w, `{"error":"name already exists"}`, http.StatusConflict)
		return
	}
	c.ID = id
	updated, ok := h.store.Update(&c)
	if !ok {
		http.Error(w, `{"error":"criterion not found"}`, http.StatusNotFound)
		return
	}
	setETag(w, h.store.ETag())
	writeJSON(w, http.StatusOK, normalizeCriterionCopy(updated))
}

// Delete DELETE /criteria/{id}（旧名路由，响应带 Deprecation 头）。
func (h *CriterionHandler) Delete(w http.ResponseWriter, r *http.Request) {
	markDeprecated(w)
	h.delete(w, r)
}

// delete 是验收标准删除核心：新名 /rubrics/{id} 与旧名 /criteria/{id} 共用。
func (h *CriterionHandler) delete(w http.ResponseWriter, r *http.Request) {
	id := r.PathValue("id")
	c, ok := h.store.Get(id)
	if !ok || !h.store.Delete(id) {
		http.Error(w, `{"error":"criterion not found"}`, http.StatusNotFound)
		return
	}
	// 引用两端闭合：场景侧的 criteria / rubricIds 引用随标准删除一起清掉。
	if c.SceneID != "" {
		if scene, ok := h.sceneStore.Get(c.SceneID); ok {
			scene.Criteria = removeID(scene.Criteria, id)
			scene.RubricIDs = removeID(scene.RubricIDs, id)
			h.sceneStore.Update(scene)
		}
	}
	setETag(w, h.store.ETag())
	w.WriteHeader(http.StatusNoContent)
}

func removeID(ids []string, target string) []string {
	out := make([]string, 0, len(ids))
	for _, id := range ids {
		if id != target {
			out = append(out, id)
		}
	}
	return out
}

// —— 评分细则 Rubric（Criterion 的新名；与 /criteria 同存储、同响应）——

// ListAllRubrics GET /rubrics（与 /criteria 同存储；新名不加 Deprecation 头）。
func (h *CriterionHandler) ListAllRubrics(w http.ResponseWriter, r *http.Request) { h.listAll(w, r) }

// GetRubric GET /rubrics/{id}（与 /criteria/{id} 同存储；新名不加 Deprecation 头）。
func (h *CriterionHandler) GetRubric(w http.ResponseWriter, r *http.Request) { h.get(w, r) }

// UpdateRubric PUT /rubrics/{id}（与 /criteria/{id} 同存储；新名不加 Deprecation 头）。
func (h *CriterionHandler) UpdateRubric(w http.ResponseWriter, r *http.Request) { h.update(w, r) }

// DeleteRubric DELETE /rubrics/{id}（与 /criteria/{id} 同存储；新名不加 Deprecation 头）。
func (h *CriterionHandler) DeleteRubric(w http.ResponseWriter, r *http.Request) { h.delete(w, r) }

// ListRubricsByLesson GET /lessons/{lessonId}/rubrics（与 /lessons/{id}/criteria 同存储；新名不加 Deprecation 头）。
func (h *CriterionHandler) ListRubricsByLesson(w http.ResponseWriter, r *http.Request) {
	h.listByLesson(w, r)
}

// CreateRubricByLesson POST /lessons/{lessonId}/rubrics（与 /lessons/{id}/criteria 同存储；新名不加 Deprecation 头）。
func (h *CriterionHandler) CreateRubricByLesson(w http.ResponseWriter, r *http.Request) {
	h.createByLesson(w, r)
}

// ListRubricsBySection GET /sections/{sectionId}/rubrics（与 /scenes/{id}/criteria 同存储）。
func (h *CriterionHandler) ListRubricsBySection(w http.ResponseWriter, r *http.Request) {
	sectionID := r.PathValue("sectionId")
	out := h.store.ListWhere("sceneId", sectionID)
	if out == nil {
		out = []*domain.Criterion{}
	}
	setETag(w, h.store.ETag())
	writeJSON(w, http.StatusOK, normalizeCriterionCopies(out))
}

// CreateRubricBySection POST /sections/{sectionId}/rubrics（与 /scenes/{id}/criteria 同存储）：
// 自动回填所属课时。
func (h *CriterionHandler) CreateRubricBySection(w http.ResponseWriter, r *http.Request) {
	sectionID := r.PathValue("sectionId")
	sc, ok := h.sceneStore.Get(sectionID)
	if !ok {
		http.Error(w, `{"error":"section not found"}`, http.StatusNotFound)
		return
	}
	h.create(w, r, sc.LessonID, sc.ID)
}
