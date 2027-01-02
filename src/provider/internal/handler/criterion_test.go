package handler

// Criterion（验收标准）测试：课时子资源 CRUD + title 唯一 + 字段校验。

import (
	"encoding/json"
	"fmt"
	"net/http"
	"testing"

	"github.com/quanttide/qtcloud-course-provider/internal/domain"
	"github.com/quanttide/qtcloud-course-provider/internal/store"
)

func setupCriterionMux() (*http.ServeMux, *store.LessonStore, *store.SceneStore) {
	ls := store.NewLessonStore()
	ss := store.NewSceneStore()
	cs := store.NewCriterionStore()
	crit := NewCriterionHandler(cs, ls, ss)

	mux := http.NewServeMux()
	mux.HandleFunc("GET /criteria", crit.ListAll)
	mux.HandleFunc("GET /criteria/{id}", crit.Get)
	mux.HandleFunc("PUT /criteria/{id}", crit.Update)
	mux.HandleFunc("DELETE /criteria/{id}", crit.Delete)
	mux.HandleFunc("GET /lessons/{lessonId}/criteria", crit.ListByLesson)
	mux.HandleFunc("POST /lessons/{lessonId}/criteria", crit.CreateByLesson)
	mux.HandleFunc("GET /scenes/{sceneId}/criteria", crit.ListByScene)
	mux.HandleFunc("POST /scenes/{sceneId}/criteria", crit.CreateByScene)
	mux.HandleFunc("GET /rubrics", crit.ListAllRubrics)
	mux.HandleFunc("GET /rubrics/{id}", crit.GetRubric)
	mux.HandleFunc("PUT /rubrics/{id}", crit.UpdateRubric)
	mux.HandleFunc("DELETE /rubrics/{id}", crit.DeleteRubric)
	mux.HandleFunc("GET /lessons/{lessonId}/rubrics", crit.ListRubricsByLesson)
	mux.HandleFunc("POST /lessons/{lessonId}/rubrics", crit.CreateRubricByLesson)
	mux.HandleFunc("GET /sections/{sectionId}/rubrics", crit.ListRubricsBySection)
	mux.HandleFunc("POST /sections/{sectionId}/rubrics", crit.CreateRubricBySection)
	return mux, ls, ss
}

func TestCriterion_CRUD(t *testing.T) {
	mux, ls, _ := setupCriterionMux()
	l := ls.Create(&domain.Lesson{Title: "课时1"})

	w := request(t, mux, "POST", fmt.Sprintf("/lessons/%s/criteria", l.ID),
		`{"title":"会连接 Zed","description":"Zed 已启动且主题配置生效"}`)
	if w.Code != http.StatusCreated {
		t.Fatalf("create status = %d; body=%s", w.Code, w.Body.String())
	}
	var c map[string]any
	json.Unmarshal(w.Body.Bytes(), &c)
	criID := c["id"].(string)
	if c["lessonId"] != l.ID {
		t.Fatalf("lessonId = %v", c["lessonId"])
	}

	// 字段校验
	w = request(t, mux, "POST", fmt.Sprintf("/lessons/%s/criteria", l.ID), `{"title":"only-title"}`)
	if w.Code != http.StatusBadRequest {
		t.Fatalf("validate status = %d", w.Code)
	}

	// 按课时列出
	w = request(t, mux, "GET", fmt.Sprintf("/lessons/%s/criteria", l.ID), "")
	if w.Code != http.StatusOK {
		t.Fatalf("list by lesson status = %d", w.Code)
	}
	var arr []map[string]any
	json.Unmarshal(w.Body.Bytes(), &arr)
	if len(arr) != 1 {
		t.Fatalf("list by lesson = %d items", len(arr))
	}

	// 全局清单
	w = request(t, mux, "GET", "/criteria", "")
	if w.Code != http.StatusOK {
		t.Fatalf("list all status = %d", w.Code)
	}

	// 更新
	w = request(t, mux, "PUT", fmt.Sprintf("/criteria/%s", criID),
		`{"title":"会连接 Zed","description":"更新后的判定规则"}`)
	if w.Code != http.StatusOK {
		t.Fatalf("update status = %d", w.Code)
	}

	// 删除
	w = request(t, mux, "DELETE", fmt.Sprintf("/criteria/%s", criID), "")
	if w.Code != http.StatusNoContent {
		t.Fatalf("delete status = %d", w.Code)
	}

	// 删除后不可见
	w = request(t, mux, "GET", fmt.Sprintf("/criteria/%s", criID), "")
	if w.Code != http.StatusNotFound {
		t.Fatalf("after delete status = %d", w.Code)
	}

	// 课时不存在
	w = request(t, mux, "POST", "/lessons/nonexistent/criteria",
		`{"title":"a/b","description":"c"}`)
	if w.Code != http.StatusNotFound {
		t.Fatalf("lesson not found status = %d", w.Code)
	}
}

func TestCriterion_SceneLevel(t *testing.T) {
	mux, ls, ss := setupCriterionMux()
	l := ls.Create(&domain.Lesson{Title: "课时1"})
	sc := ss.Create(&domain.Scene{LessonID: l.ID, Title: "开场"})

	// 场景级创建：自动回填 lessonId/sceneId
	w := request(t, mux, "POST", fmt.Sprintf("/scenes/%s/criteria", sc.ID),
		`{"title":"看完开场并完成选择","description":"进入分支前先确认终端可见"}`)
	assertStatus(t, w, 201)
	c := assertJSON(t, w)
	if c["lessonId"] != l.ID || c["sceneId"] != sc.ID {
		t.Fatalf("scene-level create = %v", c)
	}

	// 场景子路由列出
	w = request(t, mux, "GET", fmt.Sprintf("/scenes/%s/criteria", sc.ID), "")
	assertStatus(t, w, 200)
	arr := assertJSONArray(t, w)
	if len(arr) != 1 {
		t.Fatalf("ListByScene = %d, want 1", len(arr))
	}
	// 场景侧回填引用
	if scene, ok := ss.Get(sc.ID); !ok || len(scene.Criteria) != 1 || scene.Criteria[0] != c["id"] {
		t.Fatalf("scene criteria ref = %v", scene)
	}

	// 删除场景级标准时清掉场景侧引用
	w = request(t, mux, "DELETE", fmt.Sprintf("/criteria/%s", c["id"]), "")
	assertStatus(t, w, 204)
	if scene, ok := ss.Get(sc.ID); !ok || len(scene.Criteria) != 0 {
		t.Fatalf("scene criteria after delete = %v", scene)
	}

	// 场景不存在
	w = request(t, mux, "POST", "/scenes/nonexistent/criteria",
		`{"title":"a/b","description":"c"}`)
	assertStatus(t, w, 404)
}

// title 全局唯一：跨课时同名回 409。
func TestCriterion_TitleUnique(t *testing.T) {
	mux, ls, _ := setupCriterionMux()
	l1 := ls.Create(&domain.Lesson{Title: "课时1"})
	l2 := ls.Create(&domain.Lesson{Title: "课时2"})
	w := request(t, mux, "POST", fmt.Sprintf("/lessons/%s/criteria", l1.ID),
		`{"title":"唯一标准","description":"判定规则"}`)
	assertStatus(t, w, 201)
	w = request(t, mux, "POST", fmt.Sprintf("/lessons/%s/criteria", l2.ID),
		`{"title":"唯一标准","description":"判定规则"}`)
	assertStatus(t, w, 409)
}

// 评分细则 Rubric（Criterion 新名）：CRUD、points 可空与有值。
func TestRubric_CRUD(t *testing.T) {
	mux, ls, _ := setupCriterionMux()
	l := ls.Create(&domain.Lesson{Title: "课时1"})

	// 有分值
	w := request(t, mux, "POST", fmt.Sprintf("/lessons/%s/rubrics", l.ID),
		`{"title":"需求成立","description":"写清需求与验收口径","points":20}`)
	assertStatus(t, w, 201)
	data := assertJSON(t, w)
	criID := data["id"].(string)
	if data["points"] != float64(20) {
		t.Fatalf("points = %v, want 20", data["points"])
	}
	if data["lessonId"] != l.ID {
		t.Fatalf("lessonId = %v", data["lessonId"])
	}

	// 分值缺省：不强制，响应不带 points
	w = request(t, mux, "POST", fmt.Sprintf("/lessons/%s/rubrics", l.ID),
		`{"title":"交付成立","description":"成品能被客户实际使用"}`)
	assertStatus(t, w, 201)
	data = assertJSON(t, w)
	criID2 := data["id"].(string)
	if _, ok := data["points"]; ok {
		t.Fatalf("points should be absent when omitted: %v", data)
	}

	// 全局清单（与 /criteria 同存储）
	w = request(t, mux, "GET", "/rubrics", "")
	assertStatus(t, w, 200)
	if arr := assertJSONArray(t, w); len(arr) != 2 {
		t.Fatalf("GET /rubrics = %d, want 2", len(arr))
	}
	w = request(t, mux, "GET", "/criteria", "")
	assertStatus(t, w, 200)
	if arr := assertJSONArray(t, w); len(arr) != 2 {
		t.Fatalf("GET /criteria = %d, want 2", len(arr))
	}

	// 单条读取
	w = request(t, mux, "GET", "/rubrics/"+criID, "")
	assertStatus(t, w, 200)
	if assertJSON(t, w)["points"] != float64(20) {
		t.Fatalf("GET /rubrics/{id} points lost")
	}

	// 更新：改分值
	w = request(t, mux, "PUT", "/rubrics/"+criID,
		`{"title":"需求成立","description":"写清需求与验收口径","points":30}`)
	assertStatus(t, w, 200)
	if assertJSON(t, w)["points"] != float64(30) {
		t.Fatalf("update points lost")
	}

	// 删除
	w = request(t, mux, "DELETE", "/rubrics/"+criID, "")
	assertStatus(t, w, 204)
	w = request(t, mux, "GET", "/rubrics/"+criID, "")
	assertStatus(t, w, 404)

	// 课时不存在
	w = request(t, mux, "POST", "/lessons/nonexistent/rubrics",
		`{"title":"a/b","description":"c"}`)
	assertStatus(t, w, 404)

	// 清理
	w = request(t, mux, "DELETE", "/rubrics/"+criID2, "")
	assertStatus(t, w, 204)
}

// 环节级评分细则：/sections 子路由与 /scenes 子路由同存储；rubricIds ↔ criteria 双写。
func TestRubric_SectionLevelDual(t *testing.T) {
	mux, ls, ss := setupCriterionMux()
	l := ls.Create(&domain.Lesson{Title: "课时1"})
	sc := ss.Create(&domain.Scene{LessonID: l.ID, Title: "开场"})

	w := request(t, mux, "POST", fmt.Sprintf("/sections/%s/rubrics", sc.ID),
		`{"title":"看完开场","description":"进入分支前先确认终端可见","points":10}`)
	assertStatus(t, w, 201)
	data := assertJSON(t, w)
	rid := data["id"].(string)
	if data["lessonId"] != l.ID || data["sectionId"] != sc.ID || data["sceneId"] != sc.ID {
		t.Fatalf("section-level create = %v", data)
	}

	// 环节子路由列出；旧 /scenes 路径等价
	w = request(t, mux, "GET", fmt.Sprintf("/sections/%s/rubrics", sc.ID), "")
	assertStatus(t, w, 200)
	if arr := assertJSONArray(t, w); len(arr) != 1 || arr[0].(map[string]any)["id"] != rid {
		t.Fatalf("GET /sections/{id}/rubrics = %v", arr)
	}
	w = request(t, mux, "GET", fmt.Sprintf("/scenes/%s/criteria", sc.ID), "")
	assertStatus(t, w, 200)
	if arr := assertJSONArray(t, w); len(arr) != 1 || arr[0].(map[string]any)["id"] != rid {
		t.Fatalf("GET /scenes/{id}/criteria = %v", arr)
	}

	// 场景侧 citations：criteria 与 rubricIds 双写都有
	if scene, ok := ss.Get(sc.ID); !ok || len(scene.Criteria) != 1 || len(scene.RubricIDs) != 1 ||
		scene.Criteria[0] != rid || scene.RubricIDs[0] != rid {
		t.Fatalf("scene refs = %+v", scene)
	}

	// 删除后双写都清掉
	w = request(t, mux, "DELETE", "/rubrics/"+rid, "")
	assertStatus(t, w, 204)
	if scene, ok := ss.Get(sc.ID); !ok || len(scene.Criteria) != 0 || len(scene.RubricIDs) != 0 {
		t.Fatalf("scene refs after delete = %+v", scene)
	}

	// 环节不存在
	w = request(t, mux, "POST", "/sections/nonexistent/rubrics",
		`{"title":"a/b","description":"c"}`)
	assertStatus(t, w, 404)
}

// 归属移动：只改 sceneId / sectionId，不改 ID。
func TestRubric_MoveOwnership(t *testing.T) {
	mux, ls, ss := setupCriterionMux()
	l := ls.Create(&domain.Lesson{Title: "课时1"})
	sc := ss.Create(&domain.Scene{LessonID: l.ID, Title: "开场"})

	w := request(t, mux, "POST", fmt.Sprintf("/lessons/%s/rubrics", l.ID),
		`{"title":"可移交","description":"别人照文档能接手"}`)
	assertStatus(t, w, 201)
	rid := assertJSON(t, w)["id"].(string)

	// 用 sectionId 移到环节级
	w = request(t, mux, "PUT", "/rubrics/"+rid,
		fmt.Sprintf(`{"id":"%s","lessonId":"%s","sectionId":"%s","title":"可移交","description":"别人照文档能接手"}`, rid, l.ID, sc.ID))
	assertStatus(t, w, 200)
	data := assertJSON(t, w)
	if data["id"] != rid || data["sectionId"] != sc.ID || data["sceneId"] != sc.ID {
		t.Fatalf("move to section = %v", data)
	}

	// 用 sceneId 空串移回课时级（总评）
	w = request(t, mux, "PUT", "/rubrics/"+rid,
		fmt.Sprintf(`{"id":"%s","lessonId":"%s","sceneId":"","title":"可移交","description":"别人照文档能接手"}`, rid, l.ID))
	assertStatus(t, w, 200)
	data = assertJSON(t, w)
	if data["id"] != rid {
		t.Fatalf("id changed after move: %v", data)
	}
	if _, ok := data["sectionId"]; ok {
		t.Fatalf("should move back to lesson-level: %v", data)
	}
}

// 级联删除：删课时 / 删课程时评分细则一并删掉。
func TestRubric_CascadeDelete(t *testing.T) {
	mux, _, _, _, crs, _ := setupMuxWithBlueprint()

	// 删课时级联
	w := request(t, mux, "POST", "/courses", `{"title":"课","name":"c1","level":"大一"}`)
	assertStatus(t, w, 201)
	cid := decodeID(t, w)
	w = request(t, mux, "POST", "/courses/"+cid+"/lessons", `{"title":"课时级联","content":"c1/l1/index.html"}`)
	assertStatus(t, w, 201)
	lid := decodeID(t, w)
	w = request(t, mux, "POST", "/lessons/"+lid+"/rubrics", `{"title":"级联标准一","description":"判定","points":5}`)
	assertStatus(t, w, 201)
	w = request(t, mux, "DELETE", "/lessons/"+lid, "")
	assertStatus(t, w, 204)
	if len(crs.ListWhere("lessonId", lid)) != 0 {
		t.Fatalf("lesson delete left rubrics behind")
	}

	// 删课程级联（含环节级）
	w = request(t, mux, "POST", "/courses/"+cid+"/lessons", `{"title":"课程级联","content":"c1/l2/index.html"}`)
	assertStatus(t, w, 201)
	lid2 := decodeID(t, w)
	w = request(t, mux, "POST", "/lessons/"+lid2+"/sections", `{"title":"环节"}`)
	assertStatus(t, w, 201)
	sid := decodeID(t, w)
	w = request(t, mux, "POST", "/sections/"+sid+"/rubrics", `{"title":"级联标准二","description":"判定"}`)
	assertStatus(t, w, 201)
	w = request(t, mux, "DELETE", "/courses/"+cid, "")
	assertStatus(t, w, 204)
	if len(crs.List()) != 0 {
		t.Fatalf("course delete left %d rubrics behind", len(crs.List()))
	}
}
