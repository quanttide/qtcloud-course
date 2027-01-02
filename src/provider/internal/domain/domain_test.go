package domain

import (
	"encoding/json"
	"strings"
	"testing"
)

func TestCourse_JSON(t *testing.T) {
	c := Course{ID: "cour-1", Title: "数据工程", Name: "data-engineering", Level: "大三", Description: "面向真实项目的数据建模"}
	b, _ := json.Marshal(c)
	var got Course
	json.Unmarshal(b, &got)
	if got.Title != "数据工程" || got.Level != "大三" || got.Name != "data-engineering" {
		t.Fatalf("roundtrip = %+v", got)
	}
}

func TestCourse_DisplayFieldsJSON(t *testing.T) {
	c := Course{
		ID: "vibe-coding", Title: "AI编程", Name: "vibe-coding", Level: "大一", Online: true,
		Icon: "🎧", Badge: "入门", BadgeClass: "beginner",
		Audience: "不会写代码的人", Modules: []string{"照着做", "换个壳"},
		Stages:   []CourseStage{{ID: "s1", Name: "第一章", LessonIDs: []string{"less-1"}}},
		Examples: []CourseExample{{Title: "示例游戏", Action: "试玩", URL: "https://example.com/game", Note: "示例说明"}},
	}
	b, _ := json.Marshal(c)
	var got Course
	if err := json.Unmarshal(b, &got); err != nil {
		t.Fatal(err)
	}
	if got.Icon != "🎧" || len(got.Modules) != 2 || len(got.Stages) != 1 || got.Stages[0].LessonIDs[0] != "less-1" {
		t.Fatalf("roundtrip = %+v", got)
	}
	if len(got.Examples) != 1 || got.Examples[0].Title != "示例游戏" || got.Examples[0].Action != "试玩" || got.Examples[0].URL != "https://example.com/game" || got.Examples[0].Note != "示例说明" {
		t.Fatalf("examples roundtrip = %+v", got.Examples)
	}
}

func TestLesson_DisplayFieldsJSON(t *testing.T) {
	l := Lesson{
		Title: "第一课", ID: "less-1", CourseID: "cour-1", Status: LessonStatusPublished,
		LiteID: "hello-world", Description: "描述", Kicker: "第 1 课", Phase: "第一章",
		Lede: "导语", Steps: json.RawMessage(`[{"num":1}]`), Tip: "提示", Foot: "收尾",
		Type: "阅读", Duration: "5 min",
	}
	b, _ := json.Marshal(l)
	var got Lesson
	if err := json.Unmarshal(b, &got); err != nil {
		t.Fatal(err)
	}
	if got.LiteID != "hello-world" || got.Phase != "第一章" || string(got.Steps) != `[{"num":1}]` || got.Type != "阅读" || got.Duration != "5 min" {
		t.Fatalf("roundtrip = %+v", got)
	}
}

func TestLesson_JSON(t *testing.T) {
	l := Lesson{Title: "课时1", ID: "less-1", CourseID: "cour-1", Content: "data-engineering/lesson1/index.html"}
	b, _ := json.Marshal(l)
	var got Lesson
	json.Unmarshal(b, &got)
	if got.Title != "课时1" || got.CourseID != "cour-1" || got.Content == "" {
		t.Fatalf("roundtrip = %+v", got)
	}
}

func TestScene_JSON(t *testing.T) {
	sc := Scene{ID: "scene-1", LessonID: "less-1", Slug: "slug-scene-1", VideoURL: "intro.mp4", Choices: []Choice{{Label: "继续", TargetSceneID: "scene-2"}}, Criteria: []string{"cri-1"}}
	b, _ := json.Marshal(sc)
	var got Scene
	json.Unmarshal(b, &got)
	if got.VideoURL != "intro.mp4" || got.Slug != "slug-scene-1" || len(got.Choices) != 1 {
		t.Fatalf("roundtrip = %+v", got)
	}
	if len(got.Criteria) != 1 || got.Criteria[0] != "cri-1" {
		t.Fatalf("criteria roundtrip = %+v", got.Criteria)
	}
}

func TestLesson_JSONWithID(t *testing.T) {
	// 课时 ID 可缺省（结构化正文才有）：缺省时不出现在 JSON 里
	withoutID, _ := json.Marshal(Lesson{Title: "课时1", CourseID: "cour-1", Content: "a/index.html"})
	if strings.Contains(string(withoutID), `"id"`) {
		t.Fatalf("没有 ID 的课时不该输出 id：%s", withoutID)
	}
	l := Lesson{Title: "课时1", ID: "less-1", CourseID: "cour-1", Content: "a/index.html"}
	b, _ := json.Marshal(l)
	var got Lesson
	json.Unmarshal(b, &got)
	if got.ID != "less-1" || got.CourseID != "cour-1" {
		t.Fatalf("roundtrip = %+v", got)
	}
}

func TestCriterion_JSON(t *testing.T) {
	c := Criterion{ID: "cri-1", LessonID: "less-1", Title: "会连接 Zed", Description: "Zed 已启动且主题配置生效"}
	b, _ := json.Marshal(c)
	var got Criterion
	json.Unmarshal(b, &got)
	if got.ID != "cri-1" || got.LessonID != "less-1" || got.Title != "会连接 Zed" || got.Description != "Zed 已启动且主题配置生效" {
		t.Fatalf("roundtrip = %+v", got)
	}
}

func TestScene_EmptyChoices(t *testing.T) {
	sc := Scene{ID: "scene-1", LessonID: "less-1", VideoURL: "outro.mp4", Choices: []Choice{}}
	b, _ := json.Marshal(sc)
	if !strings.Contains(string(b), `"choices":[]`) {
		t.Fatalf("empty choices should serialize as [], got %s", string(b))
	}
}

func TestMakeSlug_ASCII(t *testing.T) {
	tests := []struct {
		name   string
		input  string
		prefix string
		want   string
	}{
		{"simple", "Hello World", "h-1", "hello-world"},
		{"mixed case", "Go Programming 101", "gp-1", "go-programming-101"},
		{"dash preserved", "user-guide-v2", "ug-2", "user-guide-v2"},
		{"underscore", "my_var_name", "mvn-1", "my-var-name"},
		{"special chars", "data@science#101", "ds-1", "datascience101"},
		{"trailing dash", "hello- ", "h-2", "hello"},
	}
	for _, tt := range tests {
		t.Run(tt.name, func(t *testing.T) {
			got := MakeSlug(tt.input, tt.prefix)
			if got != tt.want {
				t.Errorf("MakeSlug(%q, %q) = %q, want %q", tt.input, tt.prefix, got, tt.want)
			}
		})
	}
}

func TestMakeSlug_Chinese(t *testing.T) {
	got := MakeSlug("大数据微专业", "prog-1")
	if got != "slug-prog-1" {
		t.Errorf("MakeSlug(Chinese) = %q, want %q", got, "slug-prog-1")
	}
}

func TestMakeSlug_Empty(t *testing.T) {
	got := MakeSlug("", "e-1")
	if got != "slug-e-1" {
		t.Errorf("MakeSlug(empty) = %q, want %q", got, "slug-e-1")
	}
}

func TestNormalizeCourseGoal_DeriveFromLegacy(t *testing.T) {
	c := &Course{
		Requirement: &Requirement{Cards: []Card{{Content: "课程需求卡"}}},
		Intent:      &Intent{Cards: []Card{{Content: "课程意图卡"}}},
	}
	NormalizeCourseGoal(c)
	if c.Goal == nil || len(c.Goal.Cards) != 2 {
		t.Fatalf("goal = %+v, want 2 cards", c.Goal)
	}
	if c.Goal.Cards[0].Content != "课程需求卡" || c.Goal.Cards[1].Content != "课程意图卡" {
		t.Errorf("goal cards = %+v", c.Goal.Cards)
	}
	if c.Requirement == nil || len(c.Requirement.Cards) != 1 || c.Intent == nil || len(c.Intent.Cards) != 1 {
		t.Errorf("legacy fields must stay unchanged: %+v %+v", c.Requirement, c.Intent)
	}
}

func TestNormalizeCourseGoal_DeriveLegacyFromGoal(t *testing.T) {
	c := &Course{Goal: &Goal{Cards: []Card{{Content: "目标一"}, {Content: "目标二"}}}}
	NormalizeCourseGoal(c)
	if c.Requirement == nil || len(c.Requirement.Cards) != 2 {
		t.Fatalf("requirement = %+v, want 2 cards", c.Requirement)
	}
	if c.Intent != nil {
		t.Errorf("intent = %+v, want nil", c.Intent)
	}
}

func TestNormalizeLessonGoal_BothDirections(t *testing.T) {
	l := &Lesson{Requirement: &Card{Content: "课时需求"}, Intent: &Card{Content: "课时意图"}}
	NormalizeLessonGoal(l)
	if l.Goal == nil || len(l.Goal.Cards) != 2 {
		t.Fatalf("goal = %+v, want 2 cards", l.Goal)
	}
	if l.Requirement.Content != "课时需求" || l.Intent.Content != "课时意图" {
		t.Errorf("legacy fields changed: %+v %+v", l.Requirement, l.Intent)
	}

	l2 := &Lesson{Goal: &Goal{Cards: []Card{{Content: "一"}, {Content: "二"}}}}
	NormalizeLessonGoal(l2)
	if l2.Requirement == nil || l2.Requirement.Content != "一" || l2.Intent == nil || l2.Intent.Content != "二" {
		t.Errorf("legacy not derived: %+v %+v", l2.Requirement, l2.Intent)
	}

	l3 := &Lesson{Goal: &Goal{Cards: []Card{{Content: "唯一目标"}}}}
	NormalizeLessonGoal(l3)
	if l3.Requirement == nil || l3.Requirement.Content != "唯一目标" || l3.Intent != nil {
		t.Errorf("single card derive wrong: %+v %+v", l3.Requirement, l3.Intent)
	}
}

func TestNormalizeLessonOutline_BothDirections(t *testing.T) {
	l := &Lesson{Blueprint: &LessonBlueprint{Scenes: []string{"一"}, Criteria: []string{"甲"}, Constraints: []string{"约束"}}}
	NormalizeLessonOutline(l)
	if l.Outline == nil || len(l.Outline.Scenes) != 1 || l.Outline.Scenes[0] != "一" || l.Outline.Criteria[0] != "甲" {
		t.Fatalf("outline not derived: %+v", l.Outline)
	}
	if l.Blueprint == nil || l.Blueprint.Criteria[0] != "甲" {
		t.Errorf("legacy blueprint changed: %+v", l.Blueprint)
	}

	l2 := &Lesson{Outline: &LessonOutline{Scenes: []string{"二"}, Criteria: []string{"乙"}}}
	NormalizeLessonOutline(l2)
	if l2.Blueprint == nil || l2.Blueprint.Scenes[0] != "二" || l2.Blueprint.Criteria[0] != "乙" {
		t.Errorf("legacy not derived: %+v", l2.Blueprint)
	}

	l3 := &Lesson{}
	NormalizeLessonOutline(l3)
	if l3.Outline != nil || l3.Blueprint != nil {
		t.Errorf("empty lesson got outline: %+v %+v", l3.Outline, l3.Blueprint)
	}
}

func TestOutlineAliasShape(t *testing.T) {
	bp := &Blueprint{ID: "cour-1", Chapters: []Chapter{{Name: "第一章", Lessons: []string{"less-1"}}}}
	var o *Outline = bp
	if o.ID != "cour-1" || len(o.Chapters) != 1 || o.Chapters[0].Lessons[0] != "less-1" {
		t.Errorf("outline alias shape mismatch: %+v", o)
	}
}

func TestNormalizeScene_DualTargetSection(t *testing.T) {
	sc := &Scene{Choices: []Choice{{Label: "a", TargetSceneID: "s-1"}, {Label: "b", TargetSectionID: "s-2"}}}
	NormalizeScene(sc)
	if sc.Choices[0].TargetSectionID != "s-1" || sc.Choices[1].TargetSceneID != "s-2" {
		t.Errorf("choice dual normalize failed: %+v", sc.Choices)
	}
}

func TestNormalizeCriterion_DualSection(t *testing.T) {
	c := &Criterion{SceneID: "s-1"}
	NormalizeCriterion(c)
	if c.SectionID != "s-1" || c.SceneID != "s-1" {
		t.Errorf("criterion dual normalize failed: %+v", c)
	}
	c2 := &Criterion{SectionID: "s-2"}
	NormalizeCriterion(c2)
	if c2.SceneID != "s-2" || c2.SectionID != "s-2" {
		t.Errorf("criterion dual normalize failed: %+v", c2)
	}
}

// 评分细则 Rubric（Criterion 新名）：别名同体、points 可空与有值。
func TestRubric_Points(t *testing.T) {
	var r Rubric = Criterion{ID: "cri-1", LessonID: "less-1", Title: "需求成立", Description: "写清验收口径"}
	b, _ := json.Marshal(r)
	if strings.Contains(string(b), `"points"`) {
		t.Fatalf("points should be omitted when nil: %s", b)
	}
	pts := 20
	r.Points = &pts
	b, _ = json.Marshal(r)
	var got Rubric
	json.Unmarshal(b, &got)
	if got.Points == nil || *got.Points != 20 || got.Title != "需求成立" {
		t.Fatalf("rubric roundtrip = %+v", got)
	}
}

// 环节评分细则引用：criteria ↔ rubricIds 双写，只补缺的一侧。
func TestNormalizeScene_DualRubricIDs(t *testing.T) {
	old := &Scene{Criteria: []string{"cri-1"}}
	NormalizeScene(old)
	if len(old.RubricIDs) != 1 || old.RubricIDs[0] != "cri-1" {
		t.Errorf("criteria -> rubricIds failed: %+v", old)
	}
	cur := &Scene{RubricIDs: []string{"cri-2"}}
	NormalizeScene(cur)
	if len(cur.Criteria) != 1 || cur.Criteria[0] != "cri-2" {
		t.Errorf("rubricIds -> criteria failed: %+v", cur)
	}
	both := &Scene{Criteria: []string{"cri-3"}, RubricIDs: []string{"cri-4"}}
	NormalizeScene(both)
	if both.Criteria[0] != "cri-3" || both.RubricIDs[0] != "cri-4" {
		t.Errorf("existing values should not be rewritten: %+v", both)
	}
}
