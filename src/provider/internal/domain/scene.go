package domain

// 场景与验收标准是课程云自己的领域类型（原先复用 quanttide-course-toolkit 的 Go 包，
// 现改由本包定义，改名与字段调整不再依赖跨仓发版）。
// 场景的新名是「环节 Section」、验收标准的新名是「评分细则 Rubric」：
// 兼容期新旧并存、双读双写，收口后删旧名。

// Scene 是课时里的一段内容，互动课时的基本单元；新名 Section（环节）。
//
// 两种填充同构：视频场景填 VideoURL + Steps，图文场景填 Body；
// 两种都给 VerifyTip（怎么确认做完）与 Fallback（做不下去怎么救）。
type Scene struct {
	ID        string    `json:"id"`
	LessonID  string    `json:"lessonId"`        // 所属课时
	Title     string    `json:"title,omitempty"` // 场景标题
	Slug      string    `json:"slug"`
	VideoURL  string    `json:"videoUrl"`            // 本段视频地址（图文场景为空）
	Body      string    `json:"body,omitempty"`      // 场景正文（Markdown；视频场景留空）
	Steps     []Step    `json:"steps,omitempty"`     // 操作步骤列表
	VerifyTip string    `json:"verifyTip,omitempty"` // 验证方式
	Fallback  *Fallback `json:"fallback,omitempty"`  // 做不下去时的救援方案
	Choices   []Choice  `json:"choices"`             // 分支选项（空数组表示终结）
	SortOrder int       `json:"sortOrder,omitempty"` // 排序序号（场景顺序）
	// Criteria 引用本场景完成的验收标准（每步判定——与课时级同构，
	// 课时总验收 = 场景全过 + 跨场景约束）。旧字段（已弃用，收口后删）；
	// 新名 RubricIDs（评分细则），读接口拿旧名路由时两字段并存。
	Criteria []string `json:"criteria,omitempty"`
	// RubricIDs 是 Criteria 的新名（评分细则）；双读双写见 NormalizeScene。
	RubricIDs []string `json:"rubricIds,omitempty"`
}

// Section 是 Scene 的新名（环节）；兼容期两者是同一类型，收口后删 Scene。
type Section = Scene

// Criterion 是验收标准：课程研发阶段定义的原子单元。
// 两级归属：SceneID 为空即课时级（总验收），否则是场景级（每步判定）。
type Criterion struct {
	ID       string `json:"id"`
	LessonID string `json:"lessonId"` // 所属课时
	// SceneID 是旧字段（已弃用，收口后删）；SectionID 是新名，双读双写见 NormalizeCriterion。
	SceneID     string `json:"sceneId,omitempty"`   // 所属场景（场景级验收标准；空表示课时级）
	SectionID   string `json:"sectionId,omitempty"` // 所属环节（新名，与 sceneId 同义）
	Title       string `json:"title"`               // 标准名称（人类可读，用于展示与检索）
	Description string `json:"description"`         // 判定规则（什么算做对）
	// Points 是评分细则的分值；缺省保留、不强制（nil 表示未设分值）。
	Points *int `json:"points,omitempty"`
}

// Rubric 是 Criterion 的新名（评分细则）；兼容期两者是同一类型，收口后删 Criterion。
type Rubric = Criterion

// Fallback 是场景做不下去时的救援方案：什么情况、怎么救。
type Fallback struct {
	Title       string `json:"title"`       // 卡住的情形（人类可读）
	Description string `json:"description"` // 处置办法（怎么救回来）
}

// Step 是场景内的操作步骤。
type Step struct {
	Order   int    `json:"order"`
	Content string `json:"content"`
}

// Choice 是场景内的分支选项，用户选择后跳转到目标场景。
type Choice struct {
	Label string `json:"label"`
	// TargetSceneID 是旧字段（已弃用，收口后删）；TargetSectionID 是新名，双读双写见 NormalizeScene。
	TargetSceneID   string `json:"targetSceneId"`
	TargetSectionID string `json:"targetSectionId,omitempty"`
}

// NormalizeScene 归一化场景实体与旧字段：每个分支选项的 targetSectionId ↔ targetSceneId 双写，
// 评分细则引用 rubricIds ↔ criteria 双写，只补缺的一侧、不改写已给的字段。
func NormalizeScene(sc *Scene) {
	if sc == nil {
		return
	}
	for i := range sc.Choices {
		ch := &sc.Choices[i]
		if ch.TargetSectionID == "" && ch.TargetSceneID != "" {
			ch.TargetSectionID = ch.TargetSceneID
		}
		if ch.TargetSceneID == "" && ch.TargetSectionID != "" {
			ch.TargetSceneID = ch.TargetSectionID
		}
	}
	if len(sc.RubricIDs) == 0 && len(sc.Criteria) > 0 {
		sc.RubricIDs = append([]string(nil), sc.Criteria...)
	}
	if len(sc.Criteria) == 0 && len(sc.RubricIDs) > 0 {
		sc.Criteria = append([]string(nil), sc.RubricIDs...)
	}
}

// NormalizeCriterion 归一化验收标准归属字段的 sectionId ↔ sceneId 双写，
// 只补缺的一侧、不改写已给的字段。
func NormalizeCriterion(c *Criterion) {
	if c == nil {
		return
	}
	if c.SectionID == "" && c.SceneID != "" {
		c.SectionID = c.SceneID
	}
	if c.SceneID == "" && c.SectionID != "" {
		c.SceneID = c.SectionID
	}
}
