package handler

import (
	"encoding/json"
	"fmt"
	"net/http"
	"net/http/httptest"
	"strings"
	"testing"

	"github.com/quanttide/qtcloud-course-provider/internal/store"
)

// setupMux creates a fresh mux with all routes for testing.
func setupMux() (*http.ServeMux, *store.CourseStore, *store.LessonStore, *store.SceneStore) {
	mux, cs, ls, ss, _ := setupMuxWithCriteria()
	return mux, cs, ls, ss
}

// setupMuxWithCriteria 同上，额外返回 CriterionStore 供级联删除测试观察。
func setupMuxWithCriteria() (*http.ServeMux, *store.CourseStore, *store.LessonStore, *store.SceneStore, *store.CriterionStore) {
	mux, cs, ls, ss, crs, _ := setupMuxWithBlueprint()
	return mux, cs, ls, ss, crs
}

// setupMuxWithBlueprint 同上，额外返回蓝图存储（课时顺序按蓝图摊平）。
func setupMuxWithBlueprint() (*http.ServeMux, *store.CourseStore, *store.LessonStore, *store.SceneStore, *store.CriterionStore, *store.BlueprintStore) {
	cs := store.NewCourseStore()
	ls := store.NewLessonStore()
	ss := store.NewSceneStore()
	crs := store.NewCriterionStore()
	bps := store.NewBlueprintStore()
	lvs := store.NewLevelStore()

	ch := NewCourseHandler(cs, ls, ss, crs, lvs)
	crh := NewCourseReadHandler(cs)
	lh := NewLessonHandler(ls, cs, ss, crs, bps)
	bph := NewBlueprintHandler(bps, cs, ls)
	sh := NewSceneHandler(ss, ls)
	crith := NewCriterionHandler(crs, ls, ss)
	lvh := NewLevelHandler(lvs, cs)

	mux := http.NewServeMux()
	// Level（学年字典）
	mux.HandleFunc("GET /levels", lvh.List)
	mux.HandleFunc("POST /levels", lvh.Create)
	mux.HandleFunc("GET /levels/{id}", lvh.Get)
	mux.HandleFunc("PUT /levels/{id}", lvh.Update)
	mux.HandleFunc("DELETE /levels/{id}", lvh.Delete)
	// Course
	mux.HandleFunc("GET /courses", crh.List)
	mux.HandleFunc("GET /courses/{id}", crh.Get)
	mux.HandleFunc("POST /courses", ch.Create)
	mux.HandleFunc("PUT /courses/{id}", ch.Update)
	mux.HandleFunc("DELETE /courses/{id}", ch.Delete)
	// Lesson
	mux.HandleFunc("GET /lessons", lh.List)
	mux.HandleFunc("POST /lessons", lh.Create)
	mux.HandleFunc("GET /lessons/{id}", lh.Get)
	mux.HandleFunc("PUT /lessons/{id}", lh.Update)
	mux.HandleFunc("DELETE /lessons/{id}", lh.Delete)
	mux.HandleFunc("GET /courses/{courseId}/lessons", lh.ListByCourse)
	mux.HandleFunc("POST /courses/{courseId}/lessons", lh.CreateByCourse)
	// Scene
	mux.HandleFunc("GET /scenes/{id}", sh.Get)
	mux.HandleFunc("PUT /scenes/{id}", sh.Update)
	mux.HandleFunc("DELETE /scenes/{id}", sh.Delete)
	mux.HandleFunc("GET /lessons/{lessonId}/scenes", sh.ListByLesson)
	mux.HandleFunc("POST /lessons/{lessonId}/scenes", sh.CreateByLesson)
	// Section（新名，与 /scenes 同存储）
	mux.HandleFunc("GET /sections/{id}", sh.GetSection)
	mux.HandleFunc("PUT /sections/{id}", sh.UpdateSection)
	mux.HandleFunc("DELETE /sections/{id}", sh.DeleteSection)
	mux.HandleFunc("GET /lessons/{lessonId}/sections", sh.ListSectionsByLesson)
	mux.HandleFunc("POST /lessons/{lessonId}/sections", sh.CreateSectionByLesson)
	// Criterion
	mux.HandleFunc("GET /lessons/{lessonId}/criteria", crith.ListByLesson)
	mux.HandleFunc("POST /lessons/{lessonId}/criteria", crith.CreateByLesson)
	mux.HandleFunc("PUT /criteria/{id}", crith.Update)
	mux.HandleFunc("DELETE /criteria/{id}", crith.Delete)
	// Rubric（评分细则，Criterion 新名）
	mux.HandleFunc("GET /lessons/{lessonId}/rubrics", crith.ListRubricsByLesson)
	mux.HandleFunc("POST /lessons/{lessonId}/rubrics", crith.CreateRubricByLesson)
	mux.HandleFunc("POST /sections/{sectionId}/rubrics", crith.CreateRubricBySection)
	mux.HandleFunc("GET /sections/{sectionId}/rubrics", crith.ListRubricsBySection)
	// Blueprint（课时顺序的正本）
	mux.HandleFunc("GET /courses/{courseId}/blueprint", bph.Get)
	mux.HandleFunc("PUT /courses/{courseId}/blueprint", bph.Put)
	// Outline（新名，与 blueprint 同存储）
	mux.HandleFunc("GET /courses/{courseId}/outline", bph.GetOutline)
	mux.HandleFunc("PUT /courses/{courseId}/outline", bph.PutOutline)
	return mux, cs, ls, ss, crs, bps
}

func request(t *testing.T, mux *http.ServeMux, method, path, body string) *httptest.ResponseRecorder {
	t.Helper()
	r := httptest.NewRequest(method, path, strings.NewReader(body))
	if body != "" {
		r.Header.Set("Content-Type", "application/json")
	}
	w := httptest.NewRecorder()
	mux.ServeHTTP(w, r)
	return w
}

func assertStatus(t *testing.T, w *httptest.ResponseRecorder, want int) {
	t.Helper()
	if w.Code != want {
		t.Errorf("status = %d, want %d; body = %s", w.Code, want, w.Body.String())
	}
}

func assertJSON(t *testing.T, w *httptest.ResponseRecorder) map[string]any {
	t.Helper()
	var data map[string]any
	if err := json.Unmarshal(w.Body.Bytes(), &data); err != nil {
		t.Fatalf("invalid JSON: %v; body=%s", err, w.Body.String())
	}
	return data
}

func assertJSONArray(t *testing.T, w *httptest.ResponseRecorder) []any {
	t.Helper()
	var data []any
	if err := json.Unmarshal(w.Body.Bytes(), &data); err != nil {
		t.Fatalf("invalid JSON array: %v; body=%s", err, w.Body.String())
	}
	return data
}

// --- Course ---

func TestCourseHandler_WriteOps(t *testing.T) {
	mux, _, _, _ := setupMux()

	w := request(t, mux, "GET", "/courses", "")
	assertStatus(t, w, 200)
	assertJSONArray(t, w)

	w = request(t, mux, "POST", "/courses", `{"name":"数据工程","online":true}`)
	assertStatus(t, w, 201)
	c := assertJSON(t, w)
	cid := c["id"].(string)
	if c["id"] == "" {
		t.Fatal("id is empty")
	}
	if c["online"] != true {
		t.Fatalf("Create online = %v, want true", c["online"])
	}

	w = request(t, mux, "POST", "/courses", `{invalid`)
	assertStatus(t, w, 400)

	w = request(t, mux, "POST", "/courses", `{"name":""}`)
	assertStatus(t, w, 400)

	// 名称唯一
	w = request(t, mux, "POST", "/courses", `{"name":"数据工程"}`)
	assertStatus(t, w, 409)

	w = request(t, mux, "PUT", fmt.Sprintf("/courses/%s", cid), `{"title":"数据工程v2","name":"data-engineering","level":"研一","description":"desc","online":false,"examples":[{"title":"示例游戏","action":"试玩","url":"https://example.com/game","note":"示例说明"}]}`)
	assertStatus(t, w, 200)
	c = assertJSON(t, w)
	if c["title"] != "数据工程v2" || c["level"] != "研一" || c["online"] != false {
		t.Fatalf("Update = %v", c)
	}
	examples, ok := c["examples"].([]any)
	if !ok || len(examples) != 1 || examples[0].(map[string]any)["title"] != "示例游戏" {
		t.Fatalf("Update examples = %v", c["examples"])
	}

	w = request(t, mux, "PUT", fmt.Sprintf("/courses/%s", cid), `{`)
	assertStatus(t, w, 400)

	w = request(t, mux, "PUT", "/courses/nonexistent", `{"name":"x"}`)
	assertStatus(t, w, 404)

	w = request(t, mux, "DELETE", fmt.Sprintf("/courses/%s", cid), "")
	assertStatus(t, w, 204)
	w = request(t, mux, "DELETE", "/courses/nonexistent", "")
	assertStatus(t, w, 404)
}

// --- Lesson ---

func TestLessonHandler_CRUD(t *testing.T) {
	mux, _, _, _ := setupMux()

	w := request(t, mux, "GET", "/lessons", "")
	assertStatus(t, w, 200)
	assertJSONArray(t, w)

	// 建课程后经子路由创建课时
	w = request(t, mux, "POST", "/courses", `{"name":"生产实习"}`)
	assertStatus(t, w, 201)
	courseID := assertJSON(t, w)["id"].(string)

	w = request(t, mux, "POST", fmt.Sprintf("/courses/%s/lessons", courseID), `{"title":"课时1"}`)
	assertStatus(t, w, 201)
	l := assertJSON(t, w)
	lid := l["id"].(string)
	if l["courseId"] != courseID || lid == "" {
		t.Fatalf("Create by course = %v", l)
	}
	if l["status"] != "draft" {
		t.Fatalf("Create status = %v, want draft", l["status"])
	}

	// 显式 published 可上架；非法状态拒绝
	w = request(t, mux, "PUT", fmt.Sprintf("/lessons/%s", lid), `{"title":"课时1","courseId":"`+courseID+`","status":"published"}`)
	assertStatus(t, w, 200)
	l = assertJSON(t, w)
	if l["status"] != "published" {
		t.Fatalf("Update status = %v, want published", l["status"])
	}
	w = request(t, mux, "PUT", fmt.Sprintf("/lessons/%s", lid), `{"title":"课时1","courseId":"`+courseID+`","status":"online"}`)
	assertStatus(t, w, 400)

	// 课程不存在
	w = request(t, mux, "POST", "/courses/nonexistent/lessons", `{"title":"x"}`)
	assertStatus(t, w, 404)

	// 子路由列出课时
	w = request(t, mux, "GET", fmt.Sprintf("/courses/%s/lessons", courseID), "")
	assertStatus(t, w, 200)
	arr := assertJSONArray(t, w)
	if len(arr) != 1 {
		t.Fatalf("ListByCourse = %d, want 1", len(arr))
	}

	w = request(t, mux, "POST", "/lessons", `{invalid`)
	assertStatus(t, w, 400)

	w = request(t, mux, "POST", "/lessons", `{"title":""}`)
	assertStatus(t, w, 400)

	// title 全局唯一（跨课程也不允许重复）
	w = request(t, mux, "POST", "/lessons", `{"title":"课时1","courseId":"`+courseID+`"}`)
	assertStatus(t, w, 409)

	// 外键校验：courseId 必填且必须存在
	w = request(t, mux, "POST", "/lessons", `{"title":"无课程"}`)
	assertStatus(t, w, 400)
	w = request(t, mux, "POST", "/lessons", `{"title":"野课程","courseId":"no-such-course"}`)
	assertStatus(t, w, 400)

	w = request(t, mux, "GET", fmt.Sprintf("/lessons/%s", lid), "")
	assertStatus(t, w, 200)

	w = request(t, mux, "GET", "/lessons/nonexistent", "")
	assertStatus(t, w, 404)

	w = request(t, mux, "PUT", fmt.Sprintf("/lessons/%s", lid), `{"title":"v2","courseId":"cour-1","content":"a/index.html"}`)
	assertStatus(t, w, 200)
	l = assertJSON(t, w)
	if l["title"] != "v2" || l["content"] != "a/index.html" {
		t.Fatalf("Update = %v", l)
	}
	if l["status"] != "published" {
		t.Fatalf("Update 未带 status 应保留原状态，got %v", l["status"])
	}

	w = request(t, mux, "PUT", fmt.Sprintf("/lessons/%s", lid), `{`)
	assertStatus(t, w, 400)

	w = request(t, mux, "PUT", "/lessons/nonexistent", `{"title":"x"}`)
	assertStatus(t, w, 404)

	w = request(t, mux, "DELETE", fmt.Sprintf("/lessons/%s", lid), "")
	assertStatus(t, w, 204)
	w = request(t, mux, "DELETE", fmt.Sprintf("/lessons/%s", lid), "")
	assertStatus(t, w, 404)
	w = request(t, mux, "DELETE", "/lessons/nonexistent", "")
	assertStatus(t, w, 404)
}

// --- Scene ---

func TestSceneHandler_CRUD(t *testing.T) {
	mux, _, _, _ := setupMux()

	// List scenes under nonexistent lesson
	w := request(t, mux, "GET", "/lessons/nonexistent/scenes", "")
	assertStatus(t, w, 404)

	// Create scene under nonexistent lesson
	w = request(t, mux, "POST", "/lessons/nonexistent/scenes", `{"videoUrl":"intro.mp4"}`)
	assertStatus(t, w, 404)

	// Create a course then a lesson (lesson 需要合法 courseId)
	w = request(t, mux, "POST", "/courses", `{"name":"Git 课程"}`)
	assertStatus(t, w, 201)
	courseID := assertJSON(t, w)["id"].(string)
	w = request(t, mux, "POST", "/lessons", `{"title":"Git 入门","courseId":"`+courseID+`"}`)
	assertStatus(t, w, 201)
	l := assertJSON(t, w)
	lid := l["id"].(string)

	// List scenes (empty via nested)
	w = request(t, mux, "GET", fmt.Sprintf("/lessons/%s/scenes", lid), "")
	assertStatus(t, w, 200)
	arr := assertJSONArray(t, w)
	if len(arr) != 0 {
		t.Fatalf("ListByLesson = %d, want 0", len(arr))
	}

	// Create scene via nested route
	w = request(t, mux, "POST", fmt.Sprintf("/lessons/%s/scenes", lid), `{"title":"开场","videoUrl":"intro.mp4","choices":[{"label":"继续","targetSceneId":"scene-99"}]}`)
	assertStatus(t, w, 201)
	sc := assertJSON(t, w)
	scid := sc["id"].(string)
	if sc["videoUrl"] != "intro.mp4" || sc["lessonId"] != lid || sc["slug"] == "" {
		t.Fatalf("Create scene = %v", sc)
	}

	// Create scene with no choices
	w = request(t, mux, "POST", fmt.Sprintf("/lessons/%s/scenes", lid), `{"title":"结尾","videoUrl":"outro.mp4"}`)
	assertStatus(t, w, 201)
	sc2 := assertJSON(t, w)
	if choices, ok := sc2["choices"].([]any); !ok || len(choices) != 0 {
		t.Fatalf("outro scene choices = %v, want empty array", sc2["choices"])
	}

	// Create with invalid JSON
	w = request(t, mux, "POST", fmt.Sprintf("/lessons/%s/scenes", lid), `{`)
	assertStatus(t, w, 400)

	// List by lesson
	w = request(t, mux, "GET", fmt.Sprintf("/lessons/%s/scenes", lid), "")
	assertStatus(t, w, 200)
	arr = assertJSONArray(t, w)
	if len(arr) != 2 {
		t.Fatalf("List scenes = %d, want 2", len(arr))
	}

	// Get
	w = request(t, mux, "GET", fmt.Sprintf("/scenes/%s", scid), "")
	assertStatus(t, w, 200)

	// Update：场景全部字段都要持久化
	w = request(t, mux, "PUT", fmt.Sprintf("/scenes/%s", scid), `{
		"title":"开场 v2",
		"slug":"open-v2",
		"videoUrl":"v2.mp4",
		"body":"图文正文",
		"verifyTip":"确认已打开",
		"sortOrder":3,
		"fallback":{"title":"打不开","description":"换浏览器"},
		"steps":[{"order":1,"content":"打开页面"}],
		"choices":[{"label":"跳过","targetSceneId":"scene-3"}],
		"criteria":["cri-1"]
	}`)
	assertStatus(t, w, 200)
	sc = assertJSON(t, w)
	if sc["title"] != "开场 v2" || sc["slug"] != "open-v2" || sc["videoUrl"] != "v2.mp4" || sc["body"] != "图文正文" || sc["verifyTip"] != "确认已打开" {
		t.Fatalf("Update scene = %v", sc)
	}
	if sc["sortOrder"] != float64(3) {
		t.Fatalf("Update sortOrder = %v", sc["sortOrder"])
	}
	if fb, ok := sc["fallback"].(map[string]any); !ok || fb["title"] != "打不开" {
		t.Fatalf("Update fallback = %v", sc["fallback"])
	}
	if steps, ok := sc["steps"].([]any); !ok || len(steps) != 1 {
		t.Fatalf("Update steps = %v", sc["steps"])
	}
	if criteria, ok := sc["criteria"].([]any); !ok || len(criteria) != 1 {
		t.Fatalf("Update criteria = %v", sc["criteria"])
	}

	// Delete
	w = request(t, mux, "DELETE", fmt.Sprintf("/scenes/%s", scid), "")
	assertStatus(t, w, 204)
}

// ETag 护栏：写响应与读返回同一快照哈希；PUT 带过期 If-Match 回 412。
func TestETag_Guard(t *testing.T) {
	mux, _, _, _ := setupMux()

	w := request(t, mux, "POST", "/courses", `{"name":"数据工程"}`)
	assertStatus(t, w, 201)
	etag := w.Header().Get("ETag")
	if etag == "" {
		t.Fatal("create response missing ETag")
	}
	id := assertJSON(t, w)["id"].(string)

	w = request(t, mux, "GET", "/courses/"+id, "")
	assertStatus(t, w, 200)
	cur := w.Header().Get("ETag")
	if cur == "" || cur != etag {
		t.Fatalf("GET ETag = %q, want %q", cur, etag)
	}

	// 过期 If-Match → 412
	r := httptest.NewRequest("PUT", "/courses/"+id, strings.NewReader(`{"name":"数据工程v2"}`))
	r.Header.Set("Content-Type", "application/json")
	r.Header.Set("If-Match", `"stale"`)
	rec := httptest.NewRecorder()
	mux.ServeHTTP(rec, r)
	if rec.Code != http.StatusPreconditionFailed {
		t.Fatalf("stale If-Match status = %d, want 412", rec.Code)
	}

	// 匹配 If-Match → 200，且快照哈希变化
	r = httptest.NewRequest("PUT", "/courses/"+id, strings.NewReader(`{"name":"数据工程v2"}`))
	r.Header.Set("Content-Type", "application/json")
	r.Header.Set("If-Match", cur)
	rec = httptest.NewRecorder()
	mux.ServeHTTP(rec, r)
	if rec.Code != http.StatusOK {
		t.Fatalf("matching If-Match status = %d; body=%s", rec.Code, rec.Body.String())
	}
	if rec.Header().Get("ETag") == cur {
		t.Fatal("ETag should change after update")
	}
}

// ── 级联删除与验收标准移动 ──────────────────────────────────────────

// seedCourseTree 建一棵课程树：1 课程 → 1 课时 → 1 场景 + 1 课时级验收标准。
func seedCourseTree(t *testing.T, mux *http.ServeMux) (courseID, lessonID, sceneID, criterionID string) {
	t.Helper()
	w := request(t, mux, "POST", "/courses", `{"title":"生产实习","name":"prod","level":"大四"}`)
	if w.Code != http.StatusCreated {
		t.Fatalf("create course: %d %s", w.Code, w.Body.String())
	}
	courseID = decodeID(t, w)
	w = request(t, mux, "POST", "/courses/"+courseID+"/lessons", `{"title":"第一课","content":"prod/l1/index.html"}`)
	if w.Code != http.StatusCreated {
		t.Fatalf("create lesson: %d %s", w.Code, w.Body.String())
	}
	lessonID = decodeID(t, w)
	w = request(t, mux, "POST", "/lessons/"+lessonID+"/scenes", `{"title":"场景一","body":"正文"}`)
	if w.Code != http.StatusCreated {
		t.Fatalf("create scene: %d %s", w.Code, w.Body.String())
	}
	sceneID = decodeID(t, w)
	w = request(t, mux, "POST", "/lessons/"+lessonID+"/criteria", `{"title":"标准一","description":"判定"}`)
	if w.Code != http.StatusCreated {
		t.Fatalf("create criterion: %d %s", w.Code, w.Body.String())
	}
	criterionID = decodeID(t, w)
	return
}

func decodeID(t *testing.T, w *httptest.ResponseRecorder) string {
	t.Helper()
	var m map[string]any
	if err := json.Unmarshal(w.Body.Bytes(), &m); err != nil {
		t.Fatalf("decode id: %v", err)
	}
	id, _ := m["id"].(string)
	return id
}

func TestCourseDeleteCascade(t *testing.T) {
	mux, cs, ls, ss, crs := setupMuxWithCriteria()
	courseID, _, _, _ := seedCourseTree(t, mux)

	w := request(t, mux, "DELETE", "/courses/"+courseID, "")
	if w.Code != http.StatusNoContent {
		t.Fatalf("delete course: %d %s", w.Code, w.Body.String())
	}
	if len(cs.List()) != 0 || len(ls.List()) != 0 || len(ss.List()) != 0 || len(crs.List()) != 0 {
		t.Fatalf("级联未清空: courses=%d lessons=%d scenes=%d criteria=%d",
			len(cs.List()), len(ls.List()), len(ss.List()), len(crs.List()))
	}
}

// TestLessonListByBlueprintOrder 覆盖课时顺序取自课程蓝图：章序 → 章内序摊平成列表顺序，
// 蓝图未列出的课时排末尾，没有蓝图的课程整门按 ID。全局列表与课程子路由同序。
func TestLessonListByBlueprintOrder(t *testing.T) {
	mux, _, _, _, _, _ := setupMuxWithBlueprint()

	w := request(t, mux, "POST", "/courses", `{"name":"蓝图排序课"}`)
	assertStatus(t, w, 201)
	courseID := assertJSON(t, w)["id"].(string)

	w = request(t, mux, "POST", "/courses", `{"name":"无蓝图课"}`)
	assertStatus(t, w, 201)
	plainCourseID := assertJSON(t, w)["id"].(string)

	ids := make([]string, 0, 4)
	for _, title := range []string{"课一", "课二", "课三", "课四"} {
		w = request(t, mux, "POST", "/courses/"+courseID+"/lessons", `{"title":"`+title+`"}`)
		assertStatus(t, w, 201)
		ids = append(ids, assertJSON(t, w)["id"].(string))
	}

	// 蓝图：第一章课三、课一；第二章课四；课二没编排 → 排末尾
	body := `{"chapters":[{"name":"第一章","lessons":["` + ids[2] + `","` + ids[0] + `"]},{"name":"第二章","lessons":["` + ids[3] + `"]}]}`
	w = request(t, mux, "PUT", "/courses/"+courseID+"/blueprint", body)
	assertStatus(t, w, 201)

	want := []string{ids[2], ids[0], ids[3], ids[1]}
	w = request(t, mux, "GET", "/courses/"+courseID+"/lessons", "")
	assertStatus(t, w, 200)
	arr := assertJSONArray(t, w)
	if len(arr) != len(want) {
		t.Fatalf("ListByCourse = %d 条, want %d", len(arr), len(want))
	}
	for i, item := range arr {
		if got := item.(map[string]any)["id"]; got != want[i] {
			t.Fatalf("按蓝图排序第 %d 条 = %v, want %s", i, got, want[i])
		}
	}

	// 全局列表：本课课时也按蓝图序（Studio 课程页走这条）
	w = request(t, mux, "GET", "/lessons", "")
	assertStatus(t, w, 200)
	var got []string
	for _, item := range assertJSONArray(t, w) {
		row := item.(map[string]any)
		if row["courseId"] == courseID {
			got = append(got, row["id"].(string))
		}
	}
	for i, id := range want {
		if got[i] != id {
			t.Fatalf("全局列表第 %d 条 = %s, want %s", i, got[i], id)
		}
	}

	// 没有蓝图的课程保持按 ID（新建即顺序），不被别课蓝图影响
	w = request(t, mux, "POST", "/courses/"+plainCourseID+"/lessons", `{"title":"无蓝图课时一"}`)
	assertStatus(t, w, 201)
	plainID := assertJSON(t, w)["id"].(string)
	w = request(t, mux, "GET", "/courses/"+plainCourseID+"/lessons", "")
	assertStatus(t, w, 200)
	if id := assertJSONArray(t, w)[0].(map[string]any)["id"]; id != plainID {
		t.Fatalf("无蓝图课程首条 = %v, want %s", id, plainID)
	}

	// 蓝图里引用别的课程的课时要拒绝
	w = request(t, mux, "PUT", "/courses/"+courseID+"/blueprint",
		`{"chapters":[{"name":"第一章","lessons":["`+plainID+`"]}]}`)
	assertStatus(t, w, 400)

	// 列表 ETag 是合并课时表与蓝图表后的一个合法 entity-tag（形如 "64 位 hex"），
	// 改蓝图后必须变——否则客户端按 ETag 缓存会一直拿旧顺序
	w = request(t, mux, "GET", "/courses/"+courseID+"/lessons", "")
	assertStatus(t, w, 200)
	etagBefore := w.Header().Get("ETag")
	if len(etagBefore) != 66 || etagBefore[0] != '"' || etagBefore[65] != '"' ||
		strings.Contains(etagBefore[1:65], `"`) {
		t.Fatalf("ETag 形状不对: %q", etagBefore)
	}
	w = request(t, mux, "PUT", "/courses/"+courseID+"/blueprint",
		`{"chapters":[{"name":"第一章","lessons":["`+ids[1]+`","`+ids[0]+`"]}]}`)
	assertStatus(t, w, 200)
	w = request(t, mux, "GET", "/courses/"+courseID+"/lessons", "")
	assertStatus(t, w, 200)
	if etagAfter := w.Header().Get("ETag"); etagAfter == etagBefore {
		t.Fatalf("改蓝图后列表 ETag 未变: %q", etagAfter)
	}
	if first := assertJSONArray(t, w)[0].(map[string]any)["id"]; first != ids[1] {
		t.Fatalf("改蓝图后首条 = %v, want %s", first, ids[1])
	}
}

func TestLessonDeleteCascade(t *testing.T) {
	mux, cs, ls, ss, crs := setupMuxWithCriteria()
	_, lessonID, _, _ := seedCourseTree(t, mux)

	w := request(t, mux, "DELETE", "/lessons/"+lessonID, "")
	if w.Code != http.StatusNoContent {
		t.Fatalf("delete lesson: %d %s", w.Code, w.Body.String())
	}
	if len(ls.List()) != 0 || len(ss.List()) != 0 || len(crs.List()) != 0 {
		t.Fatalf("级联未清空: lessons=%d scenes=%d criteria=%d",
			len(ls.List()), len(ss.List()), len(crs.List()))
	}
	if len(cs.List()) != 1 {
		t.Fatalf("课程被误删: %d", len(cs.List()))
	}
}

func TestCriterionMove(t *testing.T) {
	mux, _, _, _, crs := setupMuxWithCriteria()
	_, lessonID, sceneID, criterionID := seedCourseTree(t, mux)

	// 移到本课时下的场景
	w := request(t, mux, "PUT", "/criteria/"+criterionID,
		fmt.Sprintf(`{"id":"%s","lessonId":"%s","sceneId":"%s","title":"标准一","description":"判定"}`, criterionID, lessonID, sceneID))
	if w.Code != http.StatusOK {
		t.Fatalf("move to scene: %d %s", w.Code, w.Body.String())
	}
	c, _ := crs.Get(criterionID)
	if c.SceneID != sceneID || c.ID != criterionID {
		t.Fatalf("移动后归属或 ID 不对: %+v", c)
	}

	// 没给 sceneId：沿用原归属
	w = request(t, mux, "PUT", "/criteria/"+criterionID,
		fmt.Sprintf(`{"id":"%s","lessonId":"%s","title":"标准一","description":"判定"}`, criterionID, lessonID))
	if w.Code != http.StatusOK {
		t.Fatalf("update without sceneId: %d %s", w.Code, w.Body.String())
	}
	c, _ = crs.Get(criterionID)
	if c.SceneID != sceneID {
		t.Fatalf("未显式给 sceneId 时归属被改: %+v", c)
	}

	// 显式给空串：移到课时级
	w = request(t, mux, "PUT", "/criteria/"+criterionID,
		fmt.Sprintf(`{"id":"%s","lessonId":"%s","sceneId":"","title":"标准一","description":"判定"}`, criterionID, lessonID))
	if w.Code != http.StatusOK {
		t.Fatalf("move to lesson level: %d %s", w.Code, w.Body.String())
	}
	c, _ = crs.Get(criterionID)
	if c.SceneID != "" {
		t.Fatalf("未移到课时级: %+v", c)
	}

	// 目标是别的课时的场景：阻止移动并说明原因
	w = request(t, mux, "POST", "/courses", `{"title":"另一门课","name":"other","level":"大一"}`)
	otherCourse := decodeID(t, w)
	w = request(t, mux, "POST", "/courses/"+otherCourse+"/lessons", `{"title":"另一课","content":"other/l1/index.html"}`)
	otherLesson := decodeID(t, w)
	w = request(t, mux, "POST", "/lessons/"+otherLesson+"/scenes", `{"title":"别的场景","body":"x"}`)
	otherScene := decodeID(t, w)

	w = request(t, mux, "PUT", "/criteria/"+criterionID,
		fmt.Sprintf(`{"id":"%s","lessonId":"%s","sceneId":"%s","title":"标准一","description":"判定"}`, criterionID, lessonID, otherScene))
	if w.Code != http.StatusBadRequest || !strings.Contains(w.Body.String(), "scene not in this lesson") {
		t.Fatalf("跨课时移动未阻止: %d %s", w.Code, w.Body.String())
	}
	c, _ = crs.Get(criterionID)
	if c.SceneID != "" {
		t.Fatalf("被阻止的移动仍改了归属: %+v", c)
	}
}

func TestGoalDualReadWrite(t *testing.T) {
	mux, _, _, _ := setupMux()

	// 只给旧字段建课：响应与回读都应带汇总出的 goal
	w := request(t, mux, "POST", "/courses", `{"name":"goal-dual","title":"目标双写","requirement":{"cards":[{"content":"课程需求卡"}]},"intent":{"cards":[{"content":"课程意图卡"}]}}`)
	assertStatus(t, w, 201)
	id := decodeID(t, w)
	data := assertJSON(t, w)
	goal, ok := data["goal"].(map[string]any)
	if !ok {
		t.Fatalf("POST response missing goal: %v", data)
	}
	if cards, _ := goal["cards"].([]any); len(cards) != 2 {
		t.Errorf("goal cards = %v, want 2", goal["cards"])
	}
	w = request(t, mux, "GET", "/courses/"+id, "")
	assertStatus(t, w, 200)
	if _, ok := assertJSON(t, w)["goal"]; !ok {
		t.Errorf("GET response missing goal")
	}

	// 只给 goal 更新：旧 requirement 补齐，intent 留空
	w = request(t, mux, "PUT", "/courses/"+id, `{"name":"goal-dual","title":"目标双写","goal":{"cards":[{"content":"目标卡一"},{"content":"目标卡二"}]}}`)
	assertStatus(t, w, 200)
	data = assertJSON(t, w)
	req, ok := data["requirement"].(map[string]any)
	if !ok || len(req["cards"].([]any)) != 2 {
		t.Fatalf("requirement not derived from goal: %v", data)
	}
	if _, ok := data["intent"]; ok {
		t.Errorf("intent should stay empty: %v", data)
	}

	// 课时：旧字段建课时，goal 汇总两张卡
	w = request(t, mux, "POST", "/courses/"+id+"/lessons", `{"title":"目标课时","requirement":{"content":"课时需求"},"intent":{"content":"课时意图"}}`)
	assertStatus(t, w, 201)
	lid := decodeID(t, w)
	if _, ok := assertJSON(t, w)["goal"]; !ok {
		t.Errorf("lesson POST missing goal")
	}
	w = request(t, mux, "PUT", "/lessons/"+lid, `{"title":"目标课时","goal":{"cards":[{"content":"唯一目标"}]}}`)
	assertStatus(t, w, 200)
	data = assertJSON(t, w)
	reqc, ok := data["requirement"].(map[string]any)
	if !ok || reqc["content"] != "唯一目标" {
		t.Fatalf("lesson requirement not derived: %v", data)
	}
	if _, ok := data["intent"]; ok {
		t.Errorf("lesson intent should stay empty: %v", data)
	}
}

func TestOutlineDualReadWrite(t *testing.T) {
	mux, _, _, _ := setupMux()

	// 建课与课时，只给旧字段 blueprint
	w := request(t, mux, "POST", "/courses", `{"name":"outline-dual","title":"大纲双写","online":true}`)
	assertStatus(t, w, 201)
	cid := decodeID(t, w)
	w = request(t, mux, "POST", "/courses/"+cid+"/lessons", `{"title":"大纲课时","blueprint":{"scenes":["一"],"criteria":["甲"],"constraints":["约束"]}}`)
	assertStatus(t, w, 201)
	lid := decodeID(t, w)
	data := assertJSON(t, w)
	if _, ok := data["outline"]; !ok {
		t.Fatalf("lesson POST missing outline: %v", data)
	}
	if bp, _ := data["blueprint"].(map[string]any); bp == nil || bp["scenes"] == nil {
		t.Fatalf("lesson POST lost blueprint: %v", data)
	}

	// GET 课时带 outline 与 blueprint
	w = request(t, mux, "GET", "/lessons/"+lid, "")
	assertStatus(t, w, 200)
	data = assertJSON(t, w)
	ol, _ := data["outline"].(map[string]any)
	if ol == nil || ol["scenes"].([]any)[0] != "一" {
		t.Fatalf("lesson GET outline mismatch: %v", data)
	}

	// 只给 outline 更新课时：旧 blueprint 被补齐
	w = request(t, mux, "PUT", "/lessons/"+lid, `{"title":"大纲课时","outline":{"scenes":["二"],"criteria":["乙"]}}`)
	assertStatus(t, w, 200)
	data = assertJSON(t, w)
	bp, _ := data["blueprint"].(map[string]any)
	if bp == nil || bp["scenes"].([]any)[0] != "二" {
		t.Fatalf("lesson PUT blueprint not derived: %v", data)
	}

	// 课程大纲：PUT /outline 与 /blueprint 等价（同存储）
	w = request(t, mux, "PUT", "/courses/"+cid+"/outline", `{"chapters":[{"name":"第一章","lessons":["`+lid+`"]}]}`)
	if w.Code != 200 && w.Code != 201 {
		t.Fatalf("put outline status = %d body=%s", w.Code, w.Body.String())
	}
	w = request(t, mux, "GET", "/courses/"+cid+"/blueprint", "")
	assertStatus(t, w, 200)
	if !strings.Contains(w.Body.String(), lid) {
		t.Fatalf("GET /blueprint after PUT /outline: %s", w.Body.String())
	}
	w = request(t, mux, "GET", "/courses/"+cid+"/outline", "")
	assertStatus(t, w, 200)
	if !strings.Contains(w.Body.String(), lid) {
		t.Fatalf("GET /outline after PUT /outline: %s", w.Body.String())
	}
	// 课时列表顺序仍按大纲摊平
	w = request(t, mux, "GET", "/courses/"+cid+"/lessons", "")
	assertStatus(t, w, 200)
	arr := assertJSONArray(t, w)
	if len(arr) != 1 || arr[0].(map[string]any)["id"] != lid {
		t.Fatalf("lesson order after outline: %v", arr)
	}
}

func TestSectionsDualReadWrite(t *testing.T) {
	mux, _, _, _ := setupMux()

	w := request(t, mux, "POST", "/courses", `{"name":"section-dual","title":"环节双写"}`)
	assertStatus(t, w, 201)
	cid := decodeID(t, w)
	w = request(t, mux, "POST", "/courses/"+cid+"/lessons", `{"title":"环节课时"}`)
	assertStatus(t, w, 201)
	lid := decodeID(t, w)

	// 用新路径建环节，选项只给 targetSectionId：返回同时带 targetSceneId
	body := `{"title":"开场","videoUrl":"intro.mp4","choices":[{"label":"继续","targetSectionId":"sec-2"}]}`
	w = request(t, mux, "POST", "/lessons/"+lid+"/sections", body)
	assertStatus(t, w, 201)
	sid := decodeID(t, w)
	data := assertJSON(t, w)
	ch := data["choices"].([]any)[0].(map[string]any)
	if ch["targetSectionId"] != "sec-2" || ch["targetSceneId"] != "sec-2" {
		t.Fatalf("choice dual write mismatch: %v", ch)
	}

	// 旧路径 /scenes 读到同一实体与同一双写字段
	w = request(t, mux, "GET", "/lessons/"+lid+"/scenes", "")
	assertStatus(t, w, 200)
	arr := assertJSONArray(t, w)
	if len(arr) != 1 || arr[0].(map[string]any)["id"] != sid {
		t.Fatalf("GET /scenes mismatch: %v", arr)
	}
	ch = arr[0].(map[string]any)["choices"].([]any)[0].(map[string]any)
	if ch["targetSceneId"] != "sec-2" || ch["targetSectionId"] != "sec-2" {
		t.Fatalf("GET /scenes choice dual missing: %v", ch)
	}
	w = request(t, mux, "GET", "/sections/"+sid, "")
	assertStatus(t, w, 200)
	if assertJSON(t, w)["id"] != sid {
		t.Fatalf("GET /sections mismatch")
	}

	// 旧路径建环节（只给 targetSceneId），新路径读回也带 targetSectionId
	w = request(t, mux, "POST", "/lessons/"+lid+"/scenes", `{"title":"第二步","choices":[{"label":"跳","targetSceneId":"`+sid+`"}]}`)
	assertStatus(t, w, 201)
	sid2 := decodeID(t, w)
	w = request(t, mux, "GET", "/sections/"+sid2, "")
	assertStatus(t, w, 200)
	ch = assertJSON(t, w)["choices"].([]any)[0].(map[string]any)
	if ch["targetSceneId"] != sid || ch["targetSectionId"] != sid {
		t.Fatalf("GET /sections choice not dual: %v", ch)
	}

	// 验收标准归属：PUT 用 sectionId 设归属，返回与回读同时带 sceneId / sectionId
	w = request(t, mux, "POST", "/lessons/"+lid+"/criteria", `{"title":"标准一","description":"判定"}`)
	assertStatus(t, w, 201)
	crid := decodeID(t, w)
	w = request(t, mux, "PUT", "/criteria/"+crid, `{"id":"`+crid+`","lessonId":"`+lid+`","sectionId":"`+sid+`","title":"标准一","description":"判定"}`)
	assertStatus(t, w, 200)
	data = assertJSON(t, w)
	if data["sceneId"] != sid || data["sectionId"] != sid {
		t.Fatalf("criterion sectionId not dual: %v", data)
	}
	w = request(t, mux, "GET", "/lessons/"+lid+"/criteria", "")
	assertStatus(t, w, 200)
	cr := assertJSONArray(t, w)[0].(map[string]any)
	if cr["sceneId"] != sid || cr["sectionId"] != sid {
		t.Fatalf("criterion list not dual: %v", cr)
	}
	// 用 sectionId 空串移回课时级（总评）
	w = request(t, mux, "PUT", "/criteria/"+crid, `{"id":"`+crid+`","lessonId":"`+lid+`","sectionId":"","title":"标准一","description":"判定"}`)
	assertStatus(t, w, 200)
	data = assertJSON(t, w)
	if _, ok := data["sceneId"]; ok {
		t.Fatalf("criterion should move to lesson-level: %v", data)
	}
	if _, ok := data["sectionId"]; ok {
		t.Fatalf("criterion should move to lesson-level: %v", data)
	}
}

// 弃用标记（环节 / 验收标准）：旧名路由带 Deprecation 头，新名路由不带，行为不变。
func TestDeprecationHeaders_SectionAndCriterion(t *testing.T) {
	mux, _, _, _ := setupMux()

	w := request(t, mux, "POST", "/courses", `{"title":"课","name":"depr","level":"大一"}`)
	assertStatus(t, w, 201)
	cid := decodeID(t, w)
	w = request(t, mux, "POST", "/courses/"+cid+"/lessons", `{"title":"课时","content":"c/l/index.html"}`)
	assertStatus(t, w, 201)
	lid := decodeID(t, w)

	// 环节：旧 /scenes 带 Deprecation 头，新 /sections 不带
	w = request(t, mux, "POST", "/lessons/"+lid+"/scenes", `{"title":"旧名建"}`)
	assertStatus(t, w, 201)
	if w.Header().Get("Deprecation") == "" {
		t.Errorf("POST /lessons/{id}/scenes missing Deprecation header")
	}
	sid := decodeID(t, w)
	w = request(t, mux, "POST", "/lessons/"+lid+"/sections", `{"title":"新名建"}`)
	assertStatus(t, w, 201)
	if w.Header().Get("Deprecation") != "" {
		t.Errorf("POST /lessons/{id}/sections should not carry Deprecation header")
	}
	sid2 := decodeID(t, w)
	w = request(t, mux, "GET", "/lessons/"+lid+"/scenes", "")
	assertStatus(t, w, 200)
	if w.Header().Get("Deprecation") == "" {
		t.Errorf("GET /lessons/{id}/scenes missing Deprecation header")
	}
	w = request(t, mux, "GET", "/lessons/"+lid+"/sections", "")
	assertStatus(t, w, 200)
	if w.Header().Get("Deprecation") != "" {
		t.Errorf("GET /lessons/{id}/sections should not carry Deprecation header")
	}
	w = request(t, mux, "GET", "/scenes/"+sid, "")
	assertStatus(t, w, 200)
	if w.Header().Get("Deprecation") == "" {
		t.Errorf("GET /scenes/{id} missing Deprecation header")
	}
	w = request(t, mux, "GET", "/sections/"+sid2, "")
	assertStatus(t, w, 200)
	if w.Header().Get("Deprecation") != "" {
		t.Errorf("GET /sections/{id} should not carry Deprecation header")
	}
	w = request(t, mux, "PUT", "/scenes/"+sid, `{"title":"旧名改"}`)
	assertStatus(t, w, 200)
	if w.Header().Get("Deprecation") == "" {
		t.Errorf("PUT /scenes/{id} missing Deprecation header")
	}
	w = request(t, mux, "PUT", "/sections/"+sid2, `{"title":"新名改"}`)
	assertStatus(t, w, 200)
	if w.Header().Get("Deprecation") != "" {
		t.Errorf("PUT /sections/{id} should not carry Deprecation header")
	}

	// 验收标准：旧 /criteria 带 Deprecation 头，新 /rubrics 不带
	w = request(t, mux, "POST", "/lessons/"+lid+"/criteria", `{"title":"旧名标准","description":"判定"}`)
	assertStatus(t, w, 201)
	if w.Header().Get("Deprecation") == "" {
		t.Errorf("POST /lessons/{id}/criteria missing Deprecation header")
	}
	criID := decodeID(t, w)
	w = request(t, mux, "POST", "/lessons/"+lid+"/rubrics", `{"title":"新名标准","description":"判定"}`)
	assertStatus(t, w, 201)
	if w.Header().Get("Deprecation") != "" {
		t.Errorf("POST /lessons/{id}/rubrics should not carry Deprecation header")
	}
	w = request(t, mux, "GET", "/lessons/"+lid+"/criteria", "")
	assertStatus(t, w, 200)
	if w.Header().Get("Deprecation") == "" {
		t.Errorf("GET /lessons/{id}/criteria missing Deprecation header")
	}
	w = request(t, mux, "GET", "/lessons/"+lid+"/rubrics", "")
	assertStatus(t, w, 200)
	if w.Header().Get("Deprecation") != "" {
		t.Errorf("GET /lessons/{id}/rubrics should not carry Deprecation header")
	}
	w = request(t, mux, "PUT", "/criteria/"+criID, `{"title":"旧名标准","description":"判定2"}`)
	assertStatus(t, w, 200)
	if w.Header().Get("Deprecation") == "" {
		t.Errorf("PUT /criteria/{id} missing Deprecation header")
	}
}
