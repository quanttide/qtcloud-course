package main

import (
	"encoding/json"
	"io"
	"net/http"
	"net/http/httptest"
	"os"
	"strings"
	"testing"

	"github.com/quanttide/qtcloud-course-provider/internal/config"
)

// newTestRouter 起一个身份云 mock（与生产 /qtcloud-auth 路径一致）并返回路由。
// admin-token 为管理员，user-token 为普通账号，其余为无效凭据。
func newTestRouter(t *testing.T) *http.ServeMux {
	return newTestRouterWithConfig(t, nil)
}

// newTestRouterWithConfig 同上，允许在 newRouter 前改配置（如接 mock 大模型）。
func newTestRouterWithConfig(t *testing.T, mutate func(*config.Config)) *http.ServeMux {
	t.Helper()
	auth := http.NewServeMux()
	auth.HandleFunc("GET /qtcloud-auth/userinfo", func(w http.ResponseWriter, r *http.Request) {
		switch r.Header.Get("Authorization") {
		case "Bearer admin-token":
			_, _ = w.Write([]byte(`{"sub":"admin-1","username":"admin","role":"admin"}`))
		case "Bearer user-token":
			_, _ = w.Write([]byte(`{"sub":"user-1","username":"user"}`))
		default:
			w.WriteHeader(http.StatusUnauthorized)
			_, _ = w.Write([]byte(`{"error":"unauthorized"}`))
		}
	})
	srv := httptest.NewServer(auth)
	t.Cleanup(srv.Close)
	cfg := &config.Config{Store: "memory", APIBaseURL: srv.URL}
	if mutate != nil {
		mutate(cfg)
	}
	mux, err := newRouter(cfg)
	if err != nil {
		t.Fatal(err)
	}
	return mux
}

func adminRequest(method, path, body string) *http.Request {
	var rdr io.Reader
	if body != "" {
		rdr = strings.NewReader(body)
	}
	r := httptest.NewRequest(method, path, rdr)
	if body != "" {
		r.Header.Set("Content-Type", "application/json")
	}
	r.Header.Set("Authorization", "Bearer admin-token")
	return r
}

func TestWithCORS_AllowsAuthorization(t *testing.T) {
	h := withCORS(http.HandlerFunc(func(w http.ResponseWriter, _ *http.Request) {
		w.WriteHeader(http.StatusOK)
	}))
	req := httptest.NewRequest("OPTIONS", "/courses", nil)
	req.Header.Set("Origin", "https://studio.course.cloud.quanttide.com")
	req.Header.Set("Access-Control-Request-Headers", "authorization,content-type")
	w := httptest.NewRecorder()
	h.ServeHTTP(w, req)
	if w.Code != http.StatusNoContent {
		t.Fatalf("OPTIONS status = %d, want 204", w.Code)
	}
	if got := w.Header().Get("Access-Control-Allow-Headers"); !strings.Contains(got, "Authorization") {
		t.Fatalf("Access-Control-Allow-Headers = %q, want Authorization", got)
	}
}

func TestNewRouter_Healthz(t *testing.T) {
	mux := newTestRouter(t)
	w := httptest.NewRecorder()
	r := httptest.NewRequest("GET", "/healthz", nil)
	mux.ServeHTTP(w, r)

	if w.Code != 200 {
		t.Fatalf("status = %d", w.Code)
	}
	if w.Body.String() != `{"status":"ok"}` {
		t.Fatalf("body = %s", w.Body.String())
	}
}

// 学年字典：读公开且初装六项（大一 … 研二）；写入需 admin。
func TestNewRouter_Levels(t *testing.T) {
	mux := newTestRouter(t)

	w := httptest.NewRecorder()
	mux.ServeHTTP(w, httptest.NewRequest("GET", "/levels", nil))
	if w.Code != 200 {
		t.Fatalf("GET /levels status = %d; body=%s", w.Code, w.Body.String())
	}
	var levels []map[string]any
	if err := json.Unmarshal(w.Body.Bytes(), &levels); err != nil {
		t.Fatalf("decode levels: %v (body=%s)", err, w.Body.String())
	}
	want := []string{"大一", "大二", "大三", "大四", "研一", "研二"}
	if len(levels) != len(want) {
		t.Fatalf("levels = %d, want %d", len(levels), len(want))
	}
	for i, key := range want {
		if levels[i]["key"] != key || levels[i]["id"] != key || levels[i]["enabled"] != true {
			t.Fatalf("levels[%d] = %v, want key=%s enabled=true", i, levels[i], key)
		}
	}
	if levels[0]["sortOrder"] != float64(1) {
		t.Fatalf("levels[0].sortOrder = %v", levels[0]["sortOrder"])
	}

	// 写入面无凭据 → 401
	w = httptest.NewRecorder()
	mux.ServeHTTP(w, httptest.NewRequest("POST", "/levels", strings.NewReader(`{"key":"研三"}`)))
	if w.Code != 401 {
		t.Fatalf("POST /levels without auth status = %d, want 401", w.Code)
	}

	// admin 可新增
	w = httptest.NewRecorder()
	mux.ServeHTTP(w, adminRequest("POST", "/levels", `{"key":"研三","sortOrder":7}`))
	if w.Code != 201 {
		t.Fatalf("POST /levels status = %d; body=%s", w.Code, w.Body.String())
	}
}

// getEnv is used in main.go but tested here for coverage.
func getEnv(key, fallback string) string {
	if v := os.Getenv(key); v != "" {
		return v
	}
	return fallback
}

func TestGetEnv(t *testing.T) {
	if got := getEnv("NONEXISTENT_KEY_XYZ", "default"); got != "default" {
		t.Fatalf("getEnv() = %q, want %q", got, "default")
	}
	os.Setenv("TEST_GETENV_KEY", "custom")
	defer os.Unsetenv("TEST_GETENV_KEY")
	if got := getEnv("TEST_GETENV_KEY", "default"); got != "custom" {
		t.Fatalf("getEnv() = %q, want %q", got, "custom")
	}
}

// 端到端：课程 → 课时（子路由）→ 场景 → 场景级验收标准。
func TestNewRouter_CourseTree(t *testing.T) {
	mux := newTestRouter(t)

	// 创建课程（写入需 admin token）
	w := httptest.NewRecorder()
	mux.ServeHTTP(w, adminRequest("POST", "/courses", `{"name":"生产实习"}`))
	if w.Code != 201 {
		t.Fatalf("create course status = %d; body=%s", w.Code, w.Body.String())
	}
	var c map[string]any
	json.Unmarshal(w.Body.Bytes(), &c)
	courseID := c["id"].(string)
	if courseID == "" {
		t.Fatal("course id empty")
	}

	// 目录读入口：原始实体形态 + 排序
	w = httptest.NewRecorder()
	mux.ServeHTTP(w, httptest.NewRequest("GET", "/courses", nil))
	if w.Code != 200 || !strings.Contains(w.Body.String(), courseID) {
		t.Fatalf("GET /courses: status=%d body=%s", w.Code, w.Body.String())
	}
	if strings.Contains(w.Body.String(), `"icon"`) {
		t.Fatal("目录不应包含展示适配字段（icon/badge）")
	}

	// 子路由建课时
	w = httptest.NewRecorder()
	mux.ServeHTTP(w, adminRequest("POST", "/courses/"+courseID+"/lessons", `{"title":"创立故事"}`))
	if w.Code != 201 {
		t.Fatalf("create lesson status = %d", w.Code)
	}
	var l map[string]any
	json.Unmarshal(w.Body.Bytes(), &l)
	if l["courseId"] != courseID {
		t.Fatalf("lesson courseId = %v", l["courseId"])
	}
	lessonID := l["id"].(string)

	// 建场景
	w = httptest.NewRecorder()
	mux.ServeHTTP(w, adminRequest("POST", "/lessons/"+lessonID+"/scenes", `{"title":"开场","videoUrl":"intro.mp4","choices":[]}`))
	if w.Code != 201 {
		t.Fatalf("create scene status = %d", w.Code)
	}
	var sc map[string]any
	json.Unmarshal(w.Body.Bytes(), &sc)
	sceneID := sc["id"].(string)

	// 场景级验收标准
	w = httptest.NewRecorder()
	mux.ServeHTTP(w, adminRequest("POST", "/scenes/"+sceneID+"/criteria", `{"title":"看完开场并完成选择","description":"看完开场并完成选择"}`))
	if w.Code != 201 {
		t.Fatalf("create scene criterion status = %d; body=%s", w.Code, w.Body.String())
	}
	var cri map[string]any
	json.Unmarshal(w.Body.Bytes(), &cri)
	if cri["sceneId"] != sceneID || cri["lessonId"] != lessonID {
		t.Fatalf("scene criterion = %v", cri)
	}

	// 全局清单可拉取（快照管道数据源）
	w = httptest.NewRecorder()
	mux.ServeHTTP(w, httptest.NewRequest("GET", "/criteria", nil))
	if w.Code != 200 || !strings.Contains(w.Body.String(), "看完开场并完成选择") {
		t.Fatalf("GET /criteria: status=%d", w.Code)
	}
}

func TestNewRouter_404(t *testing.T) {
	mux := newTestRouter(t)

	cases := []string{
		"GET /courses/nonexistent",
		"GET /lessons/nonexistent",
		"GET /scenes/nonexistent",
		"GET /criteria/nonexistent",
		"PUT /programs/nonexistent",
		"DELETE /programs/nonexistent",
		"GET /classes/nonexistent",
	}
	for _, tc := range cases {
		parts := strings.SplitN(tc, " ", 2)
		w := httptest.NewRecorder()
		var rdr io.Reader
		if parts[0] == "PUT" {
			rdr = strings.NewReader(`{"name":"x"}`)
		}
		r := httptest.NewRequest(parts[0], parts[1], rdr)
		if rdr != nil {
			r.Header.Set("Content-Type", "application/json")
		}
		mux.ServeHTTP(w, r)
		if w.Code != 404 {
			t.Errorf("%s: status = %d, want 404; body=%s", tc, w.Code, w.Body.String())
		}
	}
}

func TestNewRouter_BadRequest(t *testing.T) {
	mux := newTestRouter(t)

	w := httptest.NewRecorder()
	mux.ServeHTTP(w, adminRequest("POST", "/courses", `{invalid`))
	if w.Code != 400 {
		t.Fatalf("bad JSON status = %d", w.Code)
	}

	w = httptest.NewRecorder()
	mux.ServeHTTP(w, adminRequest("POST", "/courses", `{"name":""}`))
	if w.Code != 400 {
		t.Fatalf("empty name status = %d", w.Code)
	}
}

// 写入面鉴权：读公开；写需 admin；普通账号 403；无票 401。
func TestNewRouter_Auth(t *testing.T) {
	mux := newTestRouter(t)

	// 读公开
	w := httptest.NewRecorder()
	mux.ServeHTTP(w, httptest.NewRequest("GET", "/courses", nil))
	if w.Code != 200 {
		t.Fatalf("GET /courses status = %d", w.Code)
	}

	// 写无票 401
	w = httptest.NewRecorder()
	mux.ServeHTTP(w, httptest.NewRequest("POST", "/courses", strings.NewReader(`{"name":"x"}`)))
	if w.Code != 401 {
		t.Fatalf("write without token status = %d", w.Code)
	}

	// 普通账号 403
	w = httptest.NewRecorder()
	r := httptest.NewRequest("POST", "/courses", strings.NewReader(`{"name":"x"}`))
	r.Header.Set("Authorization", "Bearer user-token")
	mux.ServeHTTP(w, r)
	if w.Code != 403 {
		t.Fatalf("non-admin write status = %d", w.Code)
	}

	// 管理员 201
	w = httptest.NewRecorder()
	mux.ServeHTTP(w, adminRequest("POST", "/courses", `{"name":"x"}`))
	if w.Code != 201 {
		t.Fatalf("admin write status = %d; body=%s", w.Code, w.Body.String())
	}
}

// 端到端：课程需求/意图 → 课时需求/意图/蓝图 → 课程蓝图 → 例子 → 提示词预览 → 生成计划 → 取回计划。
func TestNewRouter_TeachingPlanFlow(t *testing.T) {
	llmSrv := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		w.Header().Set("Content-Type", "application/json")
		resp := map[string]any{
			"choices": []map[string]any{{
				"message": map[string]string{
					"role":    "assistant",
					"content": `{"title":"做出你的城市地图","scenes":["打开 WorkBuddy","点开新链接，对比着看两眼"],"criteria":["新版第一屏只有名字、一句话说明、一个开始按钮，门店信息结构与上一版完全一致"]}`,
				},
			}},
			"usage": map[string]any{"total_tokens": 42},
		}
		json.NewEncoder(w).Encode(resp)
	}))
	defer llmSrv.Close()
	mux := newTestRouterWithConfig(t, func(cfg *config.Config) {
		cfg.LLMBaseURL = llmSrv.URL
		cfg.LLMAPIKey = "test-key"
		cfg.LLMModel = "test-model"
	})

	// 建课：需求与意图随课程实体读写
	w := httptest.NewRecorder()
	mux.ServeHTTP(w, adminRequest("POST", "/courses", `{"name":"vibe-coding","title":"AI编程","requirement":{"cards":[{"title":"门槛","content":"零基础"}]},"intent":{"cards":[{"title":"定位","content":"做出有人用的东西"}]}}`))
	if w.Code != 201 {
		t.Fatalf("create course status = %d; body=%s", w.Code, w.Body.String())
	}
	var c map[string]any
	json.Unmarshal(w.Body.Bytes(), &c)
	if c["requirement"] == nil || c["intent"] == nil {
		t.Fatalf("course teaching fields missing: %v", c)
	}
	courseID := c["id"].(string)

	// 建课时：需求、意图、蓝图随课时实体读写
	lessonBody := `{"title":"复用：换个壳，又是新作品",` +
		`"requirement":{"content":"换个壳复用上一个作品的核心。"},` +
		`"intent":{"content":"只换外壳、不动核心再做一遍。"},` +
		`"blueprint":{"scenes":["打开 WorkBuddy","点开新链接，对比着试（动作随例子）"],` +
		`"criteria":["新版第一屏只有名字、一句话说明、一个开始按钮，核心与上一版完全一致（核心随例子）"]}}`
	w = httptest.NewRecorder()
	mux.ServeHTTP(w, adminRequest("POST", "/courses/"+courseID+"/lessons", lessonBody))
	if w.Code != 201 {
		t.Fatalf("create lesson status = %d; body=%s", w.Code, w.Body.String())
	}
	var l map[string]any
	json.Unmarshal(w.Body.Bytes(), &l)
	if l["requirement"] == nil || l["blueprint"] == nil {
		t.Fatalf("lesson teaching fields missing: %v", l)
	}
	lessonID := l["id"].(string)

	// 课程蓝图（写需 admin）
	bpBody := `{"chapters":[{"name":"第一章 为自己","lessons":["` + lessonID + `"]}]}`
	w = httptest.NewRecorder()
	mux.ServeHTTP(w, adminRequest("PUT", "/courses/"+courseID+"/blueprint", bpBody))
	if w.Code != 201 {
		t.Fatalf("put blueprint status = %d; body=%s", w.Code, w.Body.String())
	}
	w = httptest.NewRecorder()
	mux.ServeHTTP(w, httptest.NewRequest("GET", "/courses/"+courseID+"/blueprint", nil))
	if w.Code != 200 || !strings.Contains(w.Body.String(), lessonID) {
		t.Fatalf("get blueprint: status=%d body=%s", w.Code, w.Body.String())
	}
	w = httptest.NewRecorder()
	mux.ServeHTTP(w, httptest.NewRequest("GET", "/courses/"+courseID+"/outline", nil))
	if w.Code != 200 || !strings.Contains(w.Body.String(), lessonID) {
		t.Fatalf("get outline: status=%d body=%s", w.Code, w.Body.String())
	}
	w = httptest.NewRecorder()
	mux.ServeHTTP(w, adminRequest("PUT", "/courses/"+courseID+"/outline", bpBody))
	if w.Code != 200 && w.Code != 201 {
		t.Fatalf("put outline status = %d; body=%s", w.Code, w.Body.String())
	}

	// 例子（计划输入）
	exBody := `{"label":"门店中心版","workForm":"门店主页与城市地图","lessons":{"` + lessonID + `":{"title":"做出你的城市地图","fills":["壳＝城市地图"]}}}`
	w = httptest.NewRecorder()
	mux.ServeHTTP(w, adminRequest("PUT", "/courses/"+courseID+"/examples/storefront", exBody))
	if w.Code != 201 {
		t.Fatalf("put example status = %d; body=%s", w.Code, w.Body.String())
	}

	// 提示词预览（公开、不花钱）
	w = httptest.NewRecorder()
	mux.ServeHTTP(w, httptest.NewRequest("GET", "/courses/"+courseID+"/prompt/storefront/"+lessonID, nil))
	if w.Code != 200 || !strings.Contains(w.Body.String(), "课时目标") || !strings.Contains(w.Body.String(), "壳＝城市地图") {
		t.Fatalf("prompt preview: status=%d body=%s", w.Code, w.Body.String())
	}

	// 生成计划（写需 admin）
	planBody := `{"example":"storefront","scope":"第一章 为自己"}`
	w = httptest.NewRecorder()
	mux.ServeHTTP(w, httptest.NewRequest("POST", "/courses/"+courseID+"/plans", strings.NewReader(planBody)))
	if w.Code != 401 {
		t.Fatalf("plan without token status = %d, want 401", w.Code)
	}
	w = httptest.NewRecorder()
	mux.ServeHTTP(w, adminRequest("POST", "/courses/"+courseID+"/plans", planBody))
	if w.Code != 201 {
		t.Fatalf("create plan status = %d; body=%s", w.Code, w.Body.String())
	}
	if !strings.Contains(w.Body.String(), `"scenes":"2/2"`) || !strings.Contains(w.Body.String(), `"title":"做出你的城市地图"`) {
		t.Fatalf("plan body = %s", w.Body.String())
	}

	// 取回计划（公开，可按 example 与 scope 过滤）
	w = httptest.NewRecorder()
	mux.ServeHTTP(w, httptest.NewRequest("GET", "/courses/"+courseID+"/plans?example=storefront", nil))
	if w.Code != 200 || !strings.Contains(w.Body.String(), lessonID) {
		t.Fatalf("get plans: status=%d body=%s", w.Code, w.Body.String())
	}
}
