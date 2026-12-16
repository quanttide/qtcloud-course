package domain

// Card 是需求或意图的一张卡片：标题 + 正文。
// content 是正文本身（不是摘要），完整送入计划组装的上下文。
type Card struct {
	Title   string `json:"title,omitempty"`
	Content string `json:"content"`
}

// Requirement 是课程需求：卡片列表。
type Requirement struct {
	Cards []Card `json:"cards"`
}

// Intent 是课程意图：卡片列表。它是组装计划的判断依据，不写进输出。
type Intent struct {
	Cards []Card `json:"cards"`
}

// LessonBlueprint 是课时蓝图：场景骨架、验收文案与承接约束。
// 不含例子名物；带「（××随例子）」槽位的条目由例子填空改写。
type LessonBlueprint struct {
	Scenes      []string `json:"scenes"`
	Criteria    []string `json:"criteria"`
	Constraints []string `json:"constraints,omitempty"`
}

// Blueprint 是课程蓝图：章与章内课时 ID 顺序。
// 存储实体主键 ID = courseId（一门课一份蓝图）；课时 ID 是挂载锚点。
type Blueprint struct {
	ID       string    `json:"id"`
	Chapters []Chapter `json:"chapters"`
}

// Chapter 是蓝图里的一章：章名与章内课时 ID 列表（按序）。
// 只存课时 ID，不复制课时数据；课时属于哪一章由蓝图决定。
type Chapter struct {
	Name    string   `json:"name"`
	Lessons []string `json:"lessons"`
}

// ExampleLesson 是例子层一个课时的填空：课时标题与名物。
type ExampleLesson struct {
	Title string   `json:"title,omitempty"`
	Fills []string `json:"fills"`
}

// Example 是一个例子版本（计划输入）：贯穿作品与名物填空。
// 换例子只改这一层；它不反写蓝图。
type Example struct {
	ID       string                    `json:"id"`
	CourseID string                    `json:"courseId"`
	Version  string                    `json:"version"`
	Label    string                    `json:"label"`
	WorkForm string                    `json:"workForm"`
	Lessons  map[string]*ExampleLesson `json:"lessons"` // key：课时 ID
}

// PlanChecks 是计划的结构守恒核对：输出条数/蓝图条数。
type PlanChecks struct {
	Scenes   string `json:"scenes"`
	Criteria string `json:"criteria"`
}

// PlanLesson 是计划里的一个课时：蓝图与例子组装出的正式文本。
type PlanLesson struct {
	LessonID string     `json:"lessonId"`
	Title    string     `json:"title"`
	Scenes   []string   `json:"scenes"`
	Criteria []string   `json:"criteria"`
	Checks   PlanChecks `json:"checks"`
}

// Plan 是计划实体：某门课在某个例子版本、某个范围下组装出的正式文本。
// 计划是派生物，不反写蓝图；蓝图或例子改了就重生成。
type Plan struct {
	ID       string        `json:"id"`
	CourseID string        `json:"courseId"`
	Example  string        `json:"example"`
	Scope    string        `json:"scope"`
	Lessons  []*PlanLesson `json:"lessons"`
}
