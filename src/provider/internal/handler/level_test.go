package handler

import (
	"fmt"
	"net/http"
	"net/http/httptest"
	"strings"
	"testing"
)

func TestLevelHandler_CRUD(t *testing.T) {
	mux, _, _, _ := setupMux()

	// 初装六项，按 sortOrder 升序，enabled 缺省为 true
	w := request(t, mux, "GET", "/levels", "")
	assertStatus(t, w, 200)
	items := assertJSONArray(t, w)
	if len(items) != 6 {
		t.Fatalf("levels = %d, want 6: %v", len(items), items)
	}
	want := []string{"大一", "大二", "大三", "大四", "研一", "研二"}
	for i, key := range want {
		lv := items[i].(map[string]any)
		if lv["key"] != key || lv["id"] != key || lv["enabled"] != true {
			t.Fatalf("levels[%d] = %v, want key/id=%s enabled=true", i, lv, key)
		}
		if lv["sortOrder"] != float64(i+1) {
			t.Fatalf("levels[%d].sortOrder = %v, want %d", i, lv["sortOrder"], i+1)
		}
	}

	w = request(t, mux, "GET", "/levels/大一", "")
	assertStatus(t, w, 200)
	if assertJSON(t, w)["key"] != "大一" {
		t.Fatal("GET /levels/大一 key mismatch")
	}

	// 新建：key 必填且唯一；sortOrder 缺省排末尾
	w = request(t, mux, "POST", "/levels", `{"key":""}`)
	assertStatus(t, w, 400)
	w = request(t, mux, "POST", "/levels", `{"key":"大一"}`)
	assertStatus(t, w, 409)
	w = request(t, mux, "POST", "/levels", `{"key":"研三"}`)
	assertStatus(t, w, 201)
	created := assertJSON(t, w)
	if created["id"] != "研三" || created["sortOrder"] != float64(7) || created["enabled"] != true {
		t.Fatalf("Create level = %v", created)
	}

	// 更新：key 不可改；label/sortOrder 可改
	w = request(t, mux, "PUT", "/levels/研三", `{"key":"研四","label":"x"}`)
	assertStatus(t, w, 400)
	w = request(t, mux, "PUT", "/levels/研三", `{"label":"研究生三年级","sortOrder":8}`)
	assertStatus(t, w, 200)
	updated := assertJSON(t, w)
	if updated["key"] != "研三" || updated["label"] != "研究生三年级" || updated["sortOrder"] != float64(8) {
		t.Fatalf("Update level = %v", updated)
	}

	// If-Match 过期 → 412
	r := httptest.NewRequest("PUT", "/levels/研三", strings.NewReader(`{"label":"x"}`))
	r.Header.Set("Content-Type", "application/json")
	r.Header.Set("If-Match", `"stale"`)
	rec := httptest.NewRecorder()
	mux.ServeHTTP(rec, r)
	if rec.Code != http.StatusPreconditionFailed {
		t.Fatalf("stale If-Match status = %d, want 412", rec.Code)
	}

	w = request(t, mux, "DELETE", "/levels/研三", "")
	assertStatus(t, w, 204)
	w = request(t, mux, "GET", "/levels/研三", "")
	assertStatus(t, w, 404)
	w = request(t, mux, "DELETE", "/levels/研三", "")
	assertStatus(t, w, 404)
}

func TestLevelHandler_ReferenceGuard(t *testing.T) {
	mux, _, _, _ := setupMux()

	w := request(t, mux, "POST", "/courses", `{"name":"高级微观","level":"大一"}`)
	assertStatus(t, w, 201)
	cid := assertJSON(t, w)["id"].(string)

	// 被引用的字典项不能删除，拒绝时返回引用课程
	w = request(t, mux, "DELETE", "/levels/大一", "")
	assertStatus(t, w, 409)
	body := assertJSON(t, w)
	refs, ok := body["courses"].([]any)
	if !ok || len(refs) != 1 || refs[0] != cid {
		t.Fatalf("delete guard courses = %v, want [%s]", body["courses"], cid)
	}

	// 被引用的字典项不能停用
	w = request(t, mux, "PUT", "/levels/大一", `{"enabled":false}`)
	assertStatus(t, w, 409)
	if assertJSON(t, w)["error"] != "level is referenced by courses" {
		t.Fatal("disable guard error mismatch")
	}

	// 未被引用的可以停用；停用项不能用于新建课程
	w = request(t, mux, "PUT", "/levels/大四", `{"enabled":false}`)
	assertStatus(t, w, 200)
	if assertJSON(t, w)["enabled"] != false {
		t.Fatal("disable level failed")
	}
	w = request(t, mux, "POST", "/courses", `{"name":"新课程","level":"大四"}`)
	assertStatus(t, w, 400)
	if assertJSON(t, w)["error"] != "level is disabled" {
		t.Fatalf("disabled level error = %v", assertJSON(t, w))
	}
	// 还原
	w = request(t, mux, "PUT", "/levels/大四", `{"enabled":true}`)
	assertStatus(t, w, 200)

	// 课程 level 必须命中字典
	w = request(t, mux, "POST", "/courses", `{"name":"研究生课","level":"博士"}`)
	assertStatus(t, w, 400)
	if assertJSON(t, w)["error"] != "level not in dictionary" {
		t.Fatalf("unknown level error = %v", assertJSON(t, w))
	}
	w = request(t, mux, "PUT", "/courses/"+cid, fmt.Sprintf(`{"name":"高级微观","level":"博士"}`))
	assertStatus(t, w, 400)

	// 删除课程后字典项才能删除
	w = request(t, mux, "DELETE", "/courses/"+cid, "")
	assertStatus(t, w, 204)
	w = request(t, mux, "DELETE", "/levels/大一", "")
	assertStatus(t, w, 204)
}
