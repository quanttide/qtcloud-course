package compose

import (
	"net/http"
	"net/http/httptest"
	"strings"
	"testing"

	"github.com/quanttide/qtcloud-course-provider/internal/domain"
	"github.com/quanttide/qtcloud-course-provider/internal/llm"
)

func sampleLesson() *domain.Lesson {
	return &domain.Lesson{
		ID:       "less-2",
		Title:    "复用：换个壳，又是新作品",
		CourseID: "cour-1",
		Requirement: &domain.Card{
			Content: "换个壳复用上一个作品的核心，再做一遍。",
		},
		Intent: &domain.Card{
			Content: "只换外壳、不动核心再做一遍，体会软件的核心被复用。",
		},
		Blueprint: &domain.LessonBlueprint{
			Scenes:      []string{"打开 WorkBuddy", "点开新链接，对比着试（动作随例子）"},
			Criteria:    []string{"新版第一屏只有名字、一句话说明、一个开始按钮，核心与上一版完全一致（核心随例子）"},
			Constraints: []string{"玩具版必须是上一课的作品，不另起炉灶"},
		},
	}
}

func sampleExample() *domain.Example {
	return &domain.Example{
		ID:       "cour-1:storefront",
		CourseID: "cour-1",
		Version:  "storefront",
		Label:    "门店中心版",
		WorkForm: "门店主页与城市地图",
		Lessons: map[string]*domain.ExampleLesson{
			"less-2": {
				Title: "做出你的城市地图",
				Fills: []string{"壳＝城市地图", "验收①的核心＝门店信息结构"},
			},
		},
	}
}

func TestPromptIncludesBlueprintAndFills(t *testing.T) {
	c := New(nil)
	ex := sampleExample()
	prompt := c.Prompt(sampleLesson(), ex, ex.Lessons["less-2"])
	for _, want := range []string{
		"【课时蓝图】",
		"课时标题：复用：换个壳，又是新作品",
		"课时 ID：less-2",
		"课时目标 1：换个壳复用上一个作品的核心，再做一遍。",
		"课时目标 2：只换外壳、不动核心再做一遍，体会软件的核心被复用。",
		"约束：玩具版必须是上一课的作品，不另起炉灶",
		"场景（2 条）：",
		"验收标准（1 条）：",
		"【例子填空】（门店中心版）",
		"课时标题＝做出你的城市地图",
		"- 壳＝城市地图",
	} {
		if !strings.Contains(prompt, want) {
			t.Errorf("prompt missing %q", want)
		}
	}
}

func TestPromptFallsBackToWorkForm(t *testing.T) {
	c := New(nil)
	ex := sampleExample()
	prompt := c.Prompt(sampleLesson(), ex, nil)
	if !strings.Contains(prompt, "本课时无专属填空；贯穿作品＝门店主页与城市地图") {
		t.Errorf("prompt missing workForm fallback:\n%s", prompt)
	}
}

func TestComposeWithMockLLM(t *testing.T) {
	calls := 0
	srv := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		calls++
		w.Header().Set("Content-Type", "application/json")
		_, _ = w.Write([]byte(`{"choices":[{"message":{"content":"{\"title\":\"做出你的城市地图\",\"scenes\":[\"打开 WorkBuddy\",\"点开新链接，对比着看两眼\"],\"criteria\":[\"新版第一屏只有名字、一句话说明、一个开始按钮，门店信息结构与上一版完全一致\"]}"}}],"usage":{"total_tokens":42}}`))
	}))
	defer srv.Close()
	client := llm.New(srv.URL, "test-key", "test-model")
	client.HTTP = srv.Client()

	c := New(client)
	ex := sampleExample()
	lesson := sampleLesson()
	got, err := c.Compose(lesson, ex, ex.Lessons["less-2"])
	if err != nil {
		t.Fatalf("Compose: %v", err)
	}
	if got.LessonID != "less-2" || got.Title != "做出你的城市地图" {
		t.Errorf("plan lesson = %+v", got)
	}
	if got.Checks.Scenes != "2/2" || got.Checks.Criteria != "1/1" {
		t.Errorf("checks = %+v", got.Checks)
	}
	// 同一提示词走缓存，不再调用大模型
	if _, err := c.Compose(lesson, ex, ex.Lessons["less-2"]); err != nil {
		t.Fatalf("Compose second: %v", err)
	}
	if calls != 1 {
		t.Errorf("llm calls = %d, want 1 (cached)", calls)
	}
}

func TestComposeRequiresBlueprint(t *testing.T) {
	c := New(nil)
	lesson := sampleLesson()
	lesson.Blueprint = nil
	if _, err := c.Compose(lesson, sampleExample(), nil); err == nil {
		t.Error("missing lesson blueprint should fail")
	}
}

func TestComposeMissingKeyIsError(t *testing.T) {
	c := New(llm.New("http://127.0.0.1:1", "", "m"))
	if _, err := c.Compose(sampleLesson(), sampleExample(), nil); err == nil {
		t.Error("missing LLM key should fail")
	}
}

func TestParseModelJSON(t *testing.T) {
	content := "```json\n{\"title\":\"做出你的城市地图\",\"scenes\":[\"a\",\"b\"],\"criteria\":[\"c\"]}\n```"
	parsed, err := parseModelJSON(content)
	if err != nil {
		t.Fatalf("parse: %v", err)
	}
	if parsed.Title != "做出你的城市地图" || len(parsed.Scenes) != 2 || len(parsed.Criteria) != 1 {
		t.Errorf("parsed = %+v", parsed)
	}
}

func TestParseModelJSONInvalid(t *testing.T) {
	if _, err := parseModelJSON(`{"title":"x"}`); err == nil {
		t.Error("missing arrays should fail")
	}
}

func TestPromptGoalMatchesLegacy(t *testing.T) {
	c := New(nil)
	ex := sampleExample()
	legacy := sampleLesson()
	modern := sampleLesson()
	modern.Requirement = nil
	modern.Intent = nil
	modern.Goal = &domain.Goal{Cards: []domain.Card{
		{Content: "换个壳复用上一个作品的核心，再做一遍。"},
		{Content: "只换外壳、不动核心再做一遍，体会软件的核心被复用。"},
	}}
	got, want := c.Prompt(modern, ex, ex.Lessons["less-2"]), c.Prompt(legacy, ex, ex.Lessons["less-2"])
	if got != want {
		t.Errorf("goal prompt differs from legacy prompt\n--- goal ---\n%s\n--- legacy ---\n%s", got, want)
	}
}
