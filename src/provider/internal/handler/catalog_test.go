package handler

// 课程读入口测试：/courses 列表（ID 排序）/ 详情、课时列表（ID 排序）。

import (
	"encoding/json"
	"fmt"
	"net/http"
	"net/http/httptest"
	"testing"

	"github.com/quanttide/qtcloud-course-provider/internal/domain"
	"github.com/quanttide/qtcloud-course-provider/internal/store"
)

// setupReadMux 内存 store + 路由（与 buildMux 对齐）。
func setupReadMux() (*http.ServeMux, *store.CourseStore, *store.LessonStore) {
	cs := store.NewCourseStore()
	ls := store.NewLessonStore()
	bps := store.NewBlueprintStore()

	cr := NewCourseReadHandler(cs)
	lh := NewLessonHandler(ls, cs, store.NewSceneStore(), store.NewCriterionStore(), bps)

	mux := http.NewServeMux()
	mux.HandleFunc("GET /courses", cr.List)
	mux.HandleFunc("GET /courses/{id}", cr.Get)
	mux.HandleFunc("POST /courses", func(w http.ResponseWriter, r *http.Request) {})
	mux.HandleFunc("GET /courses/{courseId}/lessons", lh.ListByCourse)
	return mux, cs, ls
}

func TestCourseList_SortOrder(t *testing.T) {
	mux, cs, _ := setupReadMux()

	// 列表按 ID 排：ID 是自增序号，建课顺序即顺序
	c1 := cs.Create(&domain.Course{Title: "知识工作", Name: "knowledge-work", Level: "大三"})
	cs.SetID(c1, "knowledge-work")
	c2 := cs.Create(&domain.Course{Title: "数据工程", Name: "data-engineering", Level: "大三"})
	cs.SetID(c2, "data-engineering")

	req := httptest.NewRequest("GET", "/courses", nil)
	w := httptest.NewRecorder()
	mux.ServeHTTP(w, req)

	if w.Code != http.StatusOK {
		t.Fatalf("status = %d", w.Code)
	}
	var courses []map[string]any
	if err := json.Unmarshal(w.Body.Bytes(), &courses); err != nil {
		t.Fatalf("decode: %v (body=%s)", err, w.Body.String())
	}
	if len(courses) != 2 {
		t.Fatalf("courses = %d, want 2", len(courses))
	}
	if courses[0]["id"] != "data-engineering" || courses[1]["id"] != "knowledge-work" {
		t.Fatalf("order = %v", courses)
	}

	// 详情
	req = httptest.NewRequest("GET", "/courses/prod", nil)
	w = httptest.NewRecorder()
	mux.ServeHTTP(w, req)
	if w.Code != http.StatusNotFound {
		t.Fatalf("detail nonexistent status = %d", w.Code)
	}
}

// 课程没有蓝图时课时列表按 ID 兜底（less-2 排在 less-10 前）；有蓝图的顺序另测。
func TestLessonList_NoBlueprintFallsBackToID(t *testing.T) {
	mux, cs, ls := setupReadMux()
	c := cs.Create(&domain.Course{Title: "生产实习", Name: "prod", Level: "职业"})

	created := make([]*domain.Lesson, 0, 12)
	for i := 0; i < 12; i++ {
		created = append(created, ls.Create(&domain.Lesson{CourseID: c.ID, Title: fmt.Sprintf("课时%d", i+1)}))
	}

	req := httptest.NewRequest("GET", "/courses/"+c.ID+"/lessons", nil)
	w := httptest.NewRecorder()
	mux.ServeHTTP(w, req)
	if w.Code != http.StatusOK {
		t.Fatalf("status = %d", w.Code)
	}
	var lessons []map[string]any
	if err := json.Unmarshal(w.Body.Bytes(), &lessons); err != nil {
		t.Fatalf("decode: %v (body=%s)", err, w.Body.String())
	}
	if len(lessons) != len(created) {
		t.Fatalf("lessons = %d, want %d", len(lessons), len(created))
	}
	for i, l := range lessons {
		if l["id"] != created[i].ID {
			t.Fatalf("lesson[%d] = %v, want %s", i, l["id"], created[i].ID)
		}
	}
}
