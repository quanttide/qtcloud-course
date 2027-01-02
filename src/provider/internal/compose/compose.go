// Package compose 把课程蓝图、课时需求与意图、例子填空交给大模型，组装出课时计划。
//
// 组合规则来自实验室验证：蓝图给出结构与验收文案，例子填入名物；
// 条数与蓝图严格一致；需求与意图只做判断依据，不写进输出。
package compose

import (
	"crypto/sha256"
	"encoding/hex"
	"encoding/json"
	"fmt"
	"regexp"
	"strings"
	"sync"

	"github.com/quanttide/qtcloud-course-provider/internal/domain"
	"github.com/quanttide/qtcloud-course-provider/internal/llm"
)

// SystemPrompt 是组装器的固定指令：槽位替换、条数守恒、只出 JSON。
const SystemPrompt = `你是课程计划组装器。输入是某课时的“蓝图”（含课时目标、场景骨架与验收文案，部分条目带“随例子”槽位标注）与“例子填空”。任务：把填空套进蓝图，产出该课时的计划（正式文本）。

规则：
1. 没有槽位标注的条目原样保留，一个字都不改；
2. 带“（××随例子）”标注的条目，按填空改写成通顺的正式文案，语义与语气与蓝图一致；
3. 改写以“课时目标”为准：填进去之后要仍然服务这个意图；如果某个说法读起来顺但与意图相悖，换成合乎意图的说法，不要为迁就例子改变蓝图语义；
4. 课时目标是给你判断用的背景，帮助把握尺度，不要写进输出；
5. 填空给出的是具体名物，用来替换蓝图句里的泛指词（如“作品”“真实数据”“合计”“状态”“预警”），改写后的句子要读起来像原本就是这么写的，不得在原句后面追加括号说明——除非蓝图原文本身有括号；如果填空直接代入读起来别扭，可以微调语序或增删虚词，但不得改变语义；
6. 改写后的文案里不得残留“随例子”“对象”“问法”“动作”“核心”“是什么”等槽位标注字样；
7. 课时标题用填空给出的例子版标题；若填空没有给标题，沿用蓝图标题；
8. scenes 与 criteria 的条数、顺序与蓝图完全一致，不增不减、不合并拆分；
9. 只输出一个 JSON 对象，格式：{"title":"...","scenes":["..."],"criteria":["..."]}，不要输出任何其他文字。`

// Composer 持有大模型客户端与组装缓存（内存级，重启即失）。
// 缓存键是提示词的 SHA-256：蓝图、需求或例子改了，提示词变了，自然不走旧缓存。
type Composer struct {
	LLM   *llm.Client
	mu    sync.Mutex
	cache map[string]*domain.LessonPlanLesson
}

// New 创建组装器。
func New(l *llm.Client) *Composer {
	return &Composer{LLM: l, cache: map[string]*domain.LessonPlanLesson{}}
}

// Prompt 组装发给大模型的用户提示词（不调用模型，供 prompt 预览端点与调试用）。
func (c *Composer) Prompt(lesson *domain.Lesson, example *domain.Case, ex *domain.CaseLesson) string {
	var b strings.Builder
	b.WriteString("【课时蓝图】\n")
	fmt.Fprintf(&b, "课时标题：%s\n", lesson.Title)
	if lesson.ID != "" {
		fmt.Fprintf(&b, "课时 ID：%s\n", lesson.ID)
	}
	nl := *lesson
	domain.NormalizeLessonGoal(&nl)
	domain.NormalizeLessonOutline(&nl)
	if nl.Goal != nil {
		for i, card := range nl.Goal.Cards {
			if card.Content == "" {
				continue
			}
			label := "课时目标"
			if len(nl.Goal.Cards) > 1 {
				label = fmt.Sprintf("课时目标 %d", i+1)
			}
			fmt.Fprintf(&b, "%s：%s\n", label, card.Content)
		}
	}
	if nl.Outline != nil {
		if len(nl.Outline.Constraints) > 0 {
			fmt.Fprintf(&b, "约束：%s\n", strings.Join(nl.Outline.Constraints, "；"))
		}
		fmt.Fprintf(&b, "场景（%d 条）：\n", len(nl.Outline.Scenes))
		for i, scene := range nl.Outline.Scenes {
			fmt.Fprintf(&b, "%d. %s\n", i+1, scene)
		}
		fmt.Fprintf(&b, "验收标准（%d 条）：\n", len(nl.Outline.Criteria))
		for i, criterion := range nl.Outline.Criteria {
			fmt.Fprintf(&b, "%d. %s\n", i+1, criterion)
		}
	}
	b.WriteString("\n【例子填空】")
	if example != nil {
		fmt.Fprintf(&b, "（%s）\n", example.Label)
	} else {
		b.WriteString("\n")
	}
	if ex != nil {
		if ex.Title != "" {
			fmt.Fprintf(&b, "课时标题＝%s\n", ex.Title)
		}
		for _, fill := range ex.Fills {
			fmt.Fprintf(&b, "- %s\n", fill)
		}
	} else if example != nil {
		fmt.Fprintf(&b, "本课时无专属填空；贯穿作品＝%s，文案中的“作品”均指它\n", example.WorkForm)
	}
	b.WriteString("\n请按规则输出 JSON。")
	return b.String()
}

// Compose 组装单课时，命中缓存直接返回（同一提示词不重复调用大模型）。
func (c *Composer) Compose(lesson *domain.Lesson, example *domain.Case, ex *domain.CaseLesson) (*domain.LessonPlanLesson, error) {
	domain.NormalizeLessonOutline(lesson)
	if lesson.Outline == nil {
		return nil, fmt.Errorf("lesson %s has no outline", lesson.ID)
	}
	user := c.Prompt(lesson, example, ex)
	key := hashKey(SystemPrompt, user)
	c.mu.Lock()
	if hit, ok := c.cache[key]; ok {
		c.mu.Unlock()
		out := *hit
		return &out, nil
	}
	c.mu.Unlock()

	content, _, err := c.LLM.Chat(SystemPrompt, user)
	if err != nil {
		return nil, err
	}
	parsed, err := parseModelJSON(content)
	if err != nil {
		return nil, err
	}
	title := parsed.Title
	if title == "" {
		title = lesson.Title
	}
	result := &domain.LessonPlanLesson{
		LessonID: lesson.ID,
		Title:    title,
		Scenes:   parsed.Scenes,
		Criteria: parsed.Criteria,
		Checks: domain.PlanChecks{
			Scenes:   fmt.Sprintf("%d/%d", len(parsed.Scenes), len(lesson.Outline.Scenes)),
			Criteria: fmt.Sprintf("%d/%d", len(parsed.Criteria), len(lesson.Outline.Criteria)),
		},
	}
	c.mu.Lock()
	c.cache[key] = result
	c.mu.Unlock()
	out := *result
	return &out, nil
}

func hashKey(system, user string) string {
	h := sha256.New()
	h.Write([]byte(system))
	h.Write([]byte{0})
	h.Write([]byte(user))
	return hex.EncodeToString(h.Sum(nil))
}

// modelJSON 是模型输出的目标结构。
type modelJSON struct {
	Title    string   `json:"title"`
	Scenes   []string `json:"scenes"`
	Criteria []string `json:"criteria"`
}

var fenceRe = regexp.MustCompile("(?s)^```(?:json)?\\s*|\\s*```$")

// parseModelJSON 宽容解析模型输出：剥掉代码围栏，取首尾大括号之间的 JSON。
func parseModelJSON(content string) (*modelJSON, error) {
	text := fenceRe.ReplaceAllString(strings.TrimSpace(content), "")
	start, end := strings.Index(text, "{"), strings.LastIndex(text, "}")
	if start < 0 || end <= start {
		return nil, fmt.Errorf("model output has no JSON: %.200s", content)
	}
	var parsed modelJSON
	if err := json.Unmarshal([]byte(text[start:end+1]), &parsed); err != nil {
		return nil, fmt.Errorf("model JSON parse failed: %w", err)
	}
	if len(parsed.Scenes) == 0 || len(parsed.Criteria) == 0 {
		return nil, fmt.Errorf("model JSON missing scenes/criteria arrays")
	}
	return &parsed, nil
}
