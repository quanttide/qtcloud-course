package domain

// 场景与验收标准是课程云自己的领域类型（原先复用 quanttide-course-toolkit 的 Go 包，
// 现改由本包定义，改名与字段调整不再依赖跨仓发版）。

// Scene 是课时里的一段内容，互动课时的基本单元。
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
	// 课时总验收 = 场景全过 + 跨场景约束）。
	Criteria []string `json:"criteria,omitempty"`
}

// Criterion 是验收标准：课程研发阶段定义的原子单元。
// 两级归属：SceneID 为空即课时级（总验收），否则是场景级（每步判定）。
type Criterion struct {
	ID          string `json:"id"`
	LessonID    string `json:"lessonId"`          // 所属课时
	SceneID     string `json:"sceneId,omitempty"` // 所属场景（场景级验收标准；空表示课时级）
	Title       string `json:"title"`             // 标准名称（人类可读，用于展示与检索）
	Description string `json:"description"`       // 判定规则（什么算做对）
}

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
	Label         string `json:"label"`
	TargetSceneID string `json:"targetSceneId"`
}
