package handler

import (
	"encoding/json"
	"net/http"
	"net/http/httptest"
	"net/url"
	"strings"
	"testing"

	"github.com/quanttide/qtcloud-course-provider/internal/compose"
	"github.com/quanttide/qtcloud-course-provider/internal/domain"
	"github.com/quanttide/qtcloud-course-provider/internal/llm"
	"github.com/quanttide/qtcloud-course-provider/internal/store"
)

type teachingMux struct {
	mux      *http.ServeMux
	courses  *store.CourseStore
	lessons  *store.LessonStore
	courseID string
	lessonID string
}

// setupTeachingMux 起一个带 mock 大模型的课程方案组装路由（内存存储）。
func setupTeachingMux(t *testing.T) *teachingMux {
	t.Helper()
	llmSrv := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		w.Header().Set("Content-Type", "application/json")
		_, _ = w.Write([]byte(`{"choices":[{"message":{"content":"{\"title\":\"做出你的城市地图\",\"scenes\":[\"打开 WorkBuddy\",\"点开新链接，对比着看两眼\"],\"criteria\":[\"新版第一屏只有名字、一句话说明、一个开始按钮，门店信息结构与上一版完全一致\"]}"}}],"usage":{"total_tokens":42}}`))
	}))
	t.Cleanup(llmSrv.Close)

	cs := store.NewCourseStore()
	ls := store.NewLessonStore()
	bps := store.NewBlueprintStore()
	exs := store.NewExampleStore()
	pls := store.NewPlanStore()

	c := cs.Create(&domain.Course{Title: "AI编程", Name: "vibe-coding"})
	l := ls.Create(&domain.Lesson{
		Title:       "复用：换个壳，又是新作品",
		CourseID:    c.ID,
		Requirement: &domain.Card{Content: "换个壳复用上一个作品的核心，再做一遍。"},
		Intent:      &domain.Card{Content: "只换外壳、不动核心再做一遍，体会软件的核心被复用。"},
		Blueprint: &domain.LessonBlueprint{
			Scenes:   []string{"打开 WorkBuddy", "点开新链接，对比着试（动作随示例）"},
			Criteria: []string{"新版第一屏只有名字、一句话说明、一个开始按钮，核心与上一版完全一致（核心随示例）"},
		},
	})

	bph := NewBlueprintHandler(bps, cs, ls)
	exh := NewExampleHandler(exs, cs)
	client := llm.New(llmSrv.URL, "test-key", "test-model")
	client.HTTP = llmSrv.Client()
	ph := NewPlanHandler(pls, cs, ls, bps, exs, compose.New(client))

	mux := http.NewServeMux()
	mux.HandleFunc("GET /courses/{courseId}/blueprint", bph.Get)
	mux.HandleFunc("PUT /courses/{courseId}/blueprint", bph.Put)
	mux.HandleFunc("GET /courses/{courseId}/examples", exh.List)
	mux.HandleFunc("GET /courses/{courseId}/examples/{version}", exh.Get)
	mux.HandleFunc("PUT /courses/{courseId}/examples/{version}", exh.Put)
	mux.HandleFunc("GET /courses/{courseId}/cases", exh.ListCases)
	mux.HandleFunc("GET /courses/{courseId}/cases/{version}", exh.GetCase)
	mux.HandleFunc("PUT /courses/{courseId}/cases/{version}", exh.PutCase)
	mux.HandleFunc("GET /courses/{courseId}/prompt/{example}/{lessonId}", ph.Prompt)
	mux.HandleFunc("GET /courses/{courseId}/lesson-plans/preview/{case}/{lessonId}", ph.PromptPreview)
	mux.HandleFunc("POST /courses/{courseId}/plans", ph.Create)
	mux.HandleFunc("GET /courses/{courseId}/plans", ph.List)
	mux.HandleFunc("POST /courses/{courseId}/lesson-plans", ph.CreateLessonPlan)
	mux.HandleFunc("GET /courses/{courseId}/lesson-plans", ph.ListLessonPlans)

	return &teachingMux{mux: mux, courses: cs, lessons: ls, courseID: c.ID, lessonID: l.ID}
}

func TestBlueprintPutGet(t *testing.T) {
	tm := setupTeachingMux(t)
	path := "/courses/" + tm.courseID + "/blueprint"

	// 未设置时 404
	w := request(t, tm.mux, "GET", path, "")
	assertStatus(t, w, 404)

	body := `{"chapters":[{"name":"第一章 为自己","lessons":["` + tm.lessonID + `"]}]}`
	w = request(t, tm.mux, "PUT", path, body)
	assertStatus(t, w, 201)
	bp := assertJSON(t, w)
	if bp["id"] != tm.courseID {
		t.Errorf("blueprint id = %v", bp["id"])
	}

	w = request(t, tm.mux, "GET", path, "")
	assertStatus(t, w, 200)
	bp = assertJSON(t, w)
	chapters, _ := bp["chapters"].([]any)
	if len(chapters) != 1 {
		t.Fatalf("chapters = %v", bp["chapters"])
	}

	// 引用不存在的课时 → 400
	w = request(t, tm.mux, "PUT", path, `{"chapters":[{"name":"第一章","lessons":["nope"]}]}`)
	assertStatus(t, w, 400)

	// 更新已存在蓝图 → 200
	body = `{"chapters":[{"name":"第一章 为自己","lessons":["` + tm.lessonID + `"]},{"name":"第二章","lessons":[]}]}`
	w = request(t, tm.mux, "PUT", path, body)
	assertStatus(t, w, 200)
}

func TestExamplePutGetList(t *testing.T) {
	tm := setupTeachingMux(t)
	base := "/courses/" + tm.courseID + "/examples"
	body := `{"label":"门店中心版","workForm":"门店主页与城市地图","lessons":{"` + tm.lessonID + `":{"title":"做出你的城市地图","fills":["壳＝城市地图"]}}}`

	w := request(t, tm.mux, "PUT", base+"/storefront", body)
	assertStatus(t, w, 201)
	ex := assertJSON(t, w)
	if ex["version"] != "storefront" || ex["courseId"] != tm.courseID {
		t.Errorf("example = %v", ex)
	}

	w = request(t, tm.mux, "GET", base+"/storefront", "")
	assertStatus(t, w, 200)

	w = request(t, tm.mux, "GET", base, "")
	assertStatus(t, w, 200)
	var list []map[string]any
	if err := json.Unmarshal(w.Body.Bytes(), &list); err != nil || len(list) != 1 {
		t.Fatalf("examples list = %s (err=%v)", w.Body.String(), err)
	}

	w = request(t, tm.mux, "GET", base+"/missing", "")
	assertStatus(t, w, 404)

	// 覆盖更新 → 200
	body = `{"label":"门店中心版 v2","workForm":"门店主页","lessons":{}}`
	w = request(t, tm.mux, "PUT", base+"/storefront", body)
	assertStatus(t, w, 200)
}

func TestPromptPreview(t *testing.T) {
	tm := setupTeachingMux(t)
	base := "/courses/" + tm.courseID + "/examples"
	body := `{"label":"门店中心版","workForm":"门店主页","lessons":{"` + tm.lessonID + `":{"title":"做出你的城市地图","fills":["壳＝城市地图"]}}}`
	if w := request(t, tm.mux, "PUT", base+"/storefront", body); w.Code != 201 {
		t.Fatalf("put example status = %d", w.Code)
	}

	w := request(t, tm.mux, "GET", "/courses/"+tm.courseID+"/prompt/storefront/"+tm.lessonID, "")
	assertStatus(t, w, 200)
	var out map[string]string
	json.Unmarshal(w.Body.Bytes(), &out)
	for _, want := range []string{"【课时蓝图】", "课时目标 1：", "课时目标 2：", "【例子填空】", "壳＝城市地图"} {
		if !strings.Contains(out["user"], want) {
			t.Errorf("prompt user missing %q", want)
		}
	}
	if out["system"] == "" {
		t.Error("prompt system empty")
	}
}

func TestPlanCreateAndList(t *testing.T) {
	tm := setupTeachingMux(t)
	// 建蓝图与例子
	if w := request(t, tm.mux, "PUT", "/courses/"+tm.courseID+"/blueprint",
		`{"chapters":[{"name":"第一章 为自己","lessons":["`+tm.lessonID+`"]}]}`); w.Code != 201 {
		t.Fatalf("put blueprint status = %d; body=%s", w.Code, w.Body.String())
	}
	if w := request(t, tm.mux, "PUT", "/courses/"+tm.courseID+"/examples/storefront",
		`{"label":"门店中心版","workForm":"门店主页","lessons":{"`+tm.lessonID+`":{"title":"做出你的城市地图","fills":["壳＝城市地图"]}}}`); w.Code != 201 {
		t.Fatalf("put example status = %d", w.Code)
	}

	plansPath := "/courses/" + tm.courseID + "/plans"
	w := request(t, tm.mux, "POST", plansPath, `{"example":"storefront","scope":"第一章 为自己"}`)
	assertStatus(t, w, 201)
	plan := assertJSON(t, w)
	lessons, _ := plan["lessons"].([]any)
	if len(lessons) != 1 {
		t.Fatalf("plan lessons = %v", plan["lessons"])
	}
	first := lessons[0].(map[string]any)
	if first["lessonId"] != tm.lessonID || first["title"] != "做出你的城市地图" {
		t.Errorf("plan lesson = %v", first)
	}
	checks, _ := first["checks"].(map[string]any)
	if checks["scenes"] != "2/2" || checks["criteria"] != "1/1" {
		t.Errorf("checks = %v", checks)
	}

	// 取回列表（可按 example/scope 过滤）
	w = request(t, tm.mux, "GET", plansPath+"?example=storefront&scope="+url.QueryEscape("第一章 为自己"), "")
	assertStatus(t, w, 200)
	var list []map[string]any
	if err := json.Unmarshal(w.Body.Bytes(), &list); err != nil || len(list) != 1 {
		t.Fatalf("plans list = %s (err=%v)", w.Body.String(), err)
	}
	w = request(t, tm.mux, "GET", plansPath+"?example=other", "")
	assertStatus(t, w, 200)
	if err := json.Unmarshal(w.Body.Bytes(), &list); err != nil || len(list) != 0 {
		t.Fatalf("filtered plans list = %s (err=%v)", w.Body.String(), err)
	}

	// 同键覆盖重生成 → 200
	w = request(t, tm.mux, "POST", plansPath, `{"example":"storefront","scope":"第一章 为自己"}`)
	assertStatus(t, w, 200)

	// 无效范围 → 400；未知例子 → 400；单课时 scope → 201
	w = request(t, tm.mux, "POST", plansPath, `{"example":"storefront","scope":"不存在"}`)
	assertStatus(t, w, 400)
	w = request(t, tm.mux, "POST", plansPath, `{"example":"nope","scope":"all"}`)
	assertStatus(t, w, 400)
	w = request(t, tm.mux, "POST", plansPath, `{"example":"storefront","scope":"`+tm.lessonID+`"}`)
	assertStatus(t, w, 201)
}

func TestPlanMissingKeyReturns502(t *testing.T) {
	cs := store.NewCourseStore()
	ls := store.NewLessonStore()
	bps := store.NewBlueprintStore()
	exs := store.NewExampleStore()
	pls := store.NewPlanStore()
	c := cs.Create(&domain.Course{Title: "AI编程", Name: "vibe-coding"})
	l := ls.Create(&domain.Lesson{
		Title:     "课时1",
		CourseID:  c.ID,
		Blueprint: &domain.LessonBlueprint{Scenes: []string{"场景（动作随例子）"}, Criteria: []string{"验收（核心随例子）"}},
	})
	createdBP := bps.Create(&domain.Blueprint{Chapters: []domain.Chapter{{Name: "第一章", Lessons: []string{l.ID}}}})
	bps.SetID(createdBP, c.ID)
	ex := &domain.Example{ID: c.ID + ":storefront", CourseID: c.ID, Version: "storefront", Label: "门店中心版", WorkForm: "门店主页", Lessons: map[string]*domain.ExampleLesson{}}
	createdEx := exs.Create(ex)
	exs.SetID(createdEx, ex.ID)

	ph := NewPlanHandler(pls, cs, ls, bps, exs, compose.New(llm.New("http://127.0.0.1:1", "", "m")))
	mux := http.NewServeMux()
	mux.HandleFunc("POST /courses/{courseId}/plans", ph.Create)
	w := request(t, mux, "POST", "/courses/"+c.ID+"/plans", `{"example":"storefront","scope":"all"}`)
	assertStatus(t, w, 502)
}

// 案例 Case 路由与旧 /examples 同存储等价；教案 LessonPlan 路由与旧 /plans 同存储等价，条数守恒 checks 沿用。
func TestCaseAndLessonPlanRoutesEquivalent(t *testing.T) {
	tm := setupTeachingMux(t)
	if w := request(t, tm.mux, "PUT", "/courses/"+tm.courseID+"/blueprint",
		`{"chapters":[{"name":"第一章 为自己","lessons":["`+tm.lessonID+`"]}]}`); w.Code != 201 {
		t.Fatalf("put blueprint status = %d; body=%s", w.Code, w.Body.String())
	}
	body := `{"label":"门店中心版","workForm":"门店主页","lessons":{"` + tm.lessonID + `":{"title":"做出你的城市地图","fills":["壳＝城市地图"]}}}`

	// 新路径写案例，旧路径读回同一实体
	w := request(t, tm.mux, "PUT", "/courses/"+tm.courseID+"/cases/storefront", body)
	assertStatus(t, w, 201)
	if assertJSON(t, w)["version"] != "storefront" {
		t.Fatalf("case version missing")
	}
	w = request(t, tm.mux, "GET", "/courses/"+tm.courseID+"/cases/storefront", "")
	assertStatus(t, w, 200)
	wCase := request(t, tm.mux, "GET", "/courses/"+tm.courseID+"/cases/storefront", "")
	wExample := request(t, tm.mux, "GET", "/courses/"+tm.courseID+"/examples/storefront", "")
	if strings.TrimSpace(wCase.Body.String()) != strings.TrimSpace(wExample.Body.String()) {
		t.Fatalf("case get != example get: %s vs %s", wCase.Body.String(), wExample.Body.String())
	}
	wCaseList := request(t, tm.mux, "GET", "/courses/"+tm.courseID+"/cases", "")
	wExampleList := request(t, tm.mux, "GET", "/courses/"+tm.courseID+"/examples", "")
	assertStatus(t, wCaseList, 200)
	if strings.TrimSpace(wCaseList.Body.String()) != strings.TrimSpace(wExampleList.Body.String()) {
		t.Fatalf("case list != example list")
	}
	// 旧路径写案例，新路径读到
	w = request(t, tm.mux, "PUT", "/courses/"+tm.courseID+"/examples/storefront", `{"label":"v2","workForm":"门店主页","lessons":{}}`)
	assertStatus(t, w, 200)
	w = request(t, tm.mux, "GET", "/courses/"+tm.courseID+"/cases/storefront", "")
	assertStatus(t, w, 200)
	if assertJSON(t, w)["label"] != "v2" {
		t.Fatalf("PUT /examples not visible via /cases: %s", w.Body.String())
	}

	// 教案：新路径建，旧路径列表读回；条数守恒 checks 沿用
	w = request(t, tm.mux, "POST", "/courses/"+tm.courseID+"/lesson-plans", `{"example":"storefront","scope":"第一章 为自己"}`)
	assertStatus(t, w, 201)
	plan := assertJSON(t, w)
	lessons, _ := plan["lessons"].([]any)
	if len(lessons) != 1 {
		t.Fatalf("lesson-plan lessons = %v", plan["lessons"])
	}
	first := lessons[0].(map[string]any)
	checks, _ := first["checks"].(map[string]any)
	if checks["scenes"] != "2/2" || checks["criteria"] != "1/1" {
		t.Errorf("checks = %v", checks)
	}
	wNew := request(t, tm.mux, "GET", "/courses/"+tm.courseID+"/lesson-plans?example=storefront", "")
	wOld := request(t, tm.mux, "GET", "/courses/"+tm.courseID+"/plans?example=storefront", "")
	assertStatus(t, wNew, 200)
	if strings.TrimSpace(wNew.Body.String()) != strings.TrimSpace(wOld.Body.String()) {
		t.Fatalf("lesson-plans list != plans list")
	}
	// 旧路径建，新路径列表读回
	w = request(t, tm.mux, "POST", "/courses/"+tm.courseID+"/plans", `{"example":"storefront","scope":"all"}`)
	assertStatus(t, w, 201)
	wNew = request(t, tm.mux, "GET", "/courses/"+tm.courseID+"/lesson-plans?scope=all", "")
	assertStatus(t, wNew, 200)
	var list []map[string]any
	if err := json.Unmarshal(wNew.Body.Bytes(), &list); err != nil || len(list) != 1 {
		t.Fatalf("lesson-plans after POST /plans = %s (err=%v)", wNew.Body.String(), err)
	}
}

// 弃用标记：旧名路由响应带 Deprecation 头，新名路由不带；备课预览别名与 /prompt 等价。
func TestDeprecationHeadersAndPrepPreviewAlias(t *testing.T) {
	tm := setupTeachingMux(t)
	base := "/courses/" + tm.courseID
	body := `{"label":"门店中心版","workForm":"门店主页","lessons":{"` + tm.lessonID + `":{"title":"做出你的城市地图","fills":["壳＝城市地图"]}}}`

	// 蓝图：旧名带 Deprecation 头
	w := request(t, tm.mux, "PUT", base+"/blueprint", `{"chapters":[{"name":"第一章 为自己","lessons":["`+tm.lessonID+`"]}]}`)
	assertStatus(t, w, 201)
	if w.Header().Get("Deprecation") == "" {
		t.Errorf("PUT /blueprint missing Deprecation header")
	}
	w = request(t, tm.mux, "GET", base+"/blueprint", "")
	assertStatus(t, w, 200)
	if w.Header().Get("Deprecation") == "" {
		t.Errorf("GET /blueprint missing Deprecation header")
	}

	// 例子：旧名带 Deprecation 头，新名 /cases 不带
	w = request(t, tm.mux, "PUT", base+"/examples/storefront", body)
	assertStatus(t, w, 201)
	if w.Header().Get("Deprecation") == "" {
		t.Errorf("PUT /examples missing Deprecation header")
	}
	w = request(t, tm.mux, "GET", base+"/examples/storefront", "")
	assertStatus(t, w, 200)
	if w.Header().Get("Deprecation") == "" {
		t.Errorf("GET /examples missing Deprecation header")
	}
	w = request(t, tm.mux, "GET", base+"/cases/storefront", "")
	assertStatus(t, w, 200)
	if w.Header().Get("Deprecation") != "" {
		t.Errorf("GET /cases should not carry Deprecation header")
	}

	// 计划：旧名带 Deprecation 头，新名 /lesson-plans 不带
	w = request(t, tm.mux, "POST", base+"/plans", `{"example":"storefront","scope":"第一章 为自己"}`)
	assertStatus(t, w, 201)
	if w.Header().Get("Deprecation") == "" {
		t.Errorf("POST /plans missing Deprecation header")
	}
	w = request(t, tm.mux, "GET", base+"/plans", "")
	assertStatus(t, w, 200)
	if w.Header().Get("Deprecation") == "" {
		t.Errorf("GET /plans missing Deprecation header")
	}
	w = request(t, tm.mux, "GET", base+"/lesson-plans", "")
	assertStatus(t, w, 200)
	if w.Header().Get("Deprecation") != "" {
		t.Errorf("GET /lesson-plans should not carry Deprecation header")
	}

	// 备课预览：旧名 /prompt 带 Deprecation 头；别名 /lesson-plans/preview/{case}/{lessonId} 不带且响应相等
	w = request(t, tm.mux, "GET", base+"/prompt/storefront/"+tm.lessonID, "")
	assertStatus(t, w, 200)
	if w.Header().Get("Deprecation") == "" {
		t.Errorf("GET /prompt missing Deprecation header")
	}
	oldBody := strings.TrimSpace(w.Body.String())
	w = request(t, tm.mux, "GET", base+"/lesson-plans/preview/storefront/"+tm.lessonID, "")
	assertStatus(t, w, 200)
	if w.Header().Get("Deprecation") != "" {
		t.Errorf("GET /lesson-plans/preview should not carry Deprecation header")
	}
	if strings.TrimSpace(w.Body.String()) != oldBody {
		t.Fatalf("preview alias != prompt: %s vs %s", w.Body.String(), oldBody)
	}
	// 不存在的案例 → 404
	w = request(t, tm.mux, "GET", base+"/lesson-plans/preview/nope/"+tm.lessonID, "")
	assertStatus(t, w, 404)
}
