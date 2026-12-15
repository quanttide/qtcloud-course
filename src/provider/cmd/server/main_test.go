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
	mux, err := newRouter(&config.Config{Store: "memory", APIBaseURL: srv.URL})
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
