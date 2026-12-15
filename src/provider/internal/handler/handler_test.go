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
	cs := store.NewCourseStore()
	ls := store.NewLessonStore()
	ss := store.NewSceneStore()

	ch := NewCourseHandler(cs)
	crh := NewCourseReadHandler(cs)
	lh := NewLessonHandler(ls, cs)
	sh := NewSceneHandler(ss, ls)

	mux := http.NewServeMux()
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
	return mux, cs, ls, ss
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

	w = request(t, mux, "POST", "/courses", `{"name":"数据工程"}`)
	assertStatus(t, w, 201)
	c := assertJSON(t, w)
	cid := c["id"].(string)
	if c["id"] == "" {
		t.Fatal("id is empty")
	}

	w = request(t, mux, "POST", "/courses", `{invalid`)
	assertStatus(t, w, 400)

	w = request(t, mux, "POST", "/courses", `{"name":""}`)
	assertStatus(t, w, 400)

	// 名称唯一
	w = request(t, mux, "POST", "/courses", `{"name":"数据工程"}`)
	assertStatus(t, w, 409)

	w = request(t, mux, "PUT", fmt.Sprintf("/courses/%s", cid), `{"title":"数据工程v2","name":"data-engineering","level":"高阶","description":"desc"}`)
	assertStatus(t, w, 200)
	c = assertJSON(t, w)
	if c["title"] != "数据工程v2" || c["level"] != "高阶" {
		t.Fatalf("Update = %v", c)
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
