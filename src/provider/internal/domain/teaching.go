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

// Goal 是课程与课时的目标：卡片列表。它收编原「需求 + 意图」，
// 是术语改名 patch 段的新字段；兼容期内与旧 requirement / intent 双读双写。
type Goal struct {
	Cards []Card `json:"cards"`
}

// NormalizeCourseGoal 归一化课程目标与旧字段，只补缺的一侧、不改写已给的字段。
// 读：goal 缺失时由 requirement.cards + intent.cards 汇总。
// 写：只给 goal 时，requirement 收下全部卡片（intent 留空）。
func NormalizeCourseGoal(c *Course) {
	if c == nil {
		return
	}
	if c.Goal == nil {
		cards := make([]Card, 0)
		if c.Requirement != nil {
			cards = append(cards, c.Requirement.Cards...)
		}
		if c.Intent != nil {
			cards = append(cards, c.Intent.Cards...)
		}
		if len(cards) > 0 {
			c.Goal = &Goal{Cards: cards}
		}
	}
	if c.Requirement == nil && c.Intent == nil && c.Goal != nil && len(c.Goal.Cards) > 0 {
		c.Requirement = &Requirement{Cards: append([]Card(nil), c.Goal.Cards...)}
	}
}

// NormalizeLessonGoal 同上，课时级：旧 requirement / intent 各一张卡片。
func NormalizeLessonGoal(l *Lesson) {
	if l == nil {
		return
	}
	if l.Goal == nil {
		cards := make([]Card, 0, 2)
		if l.Requirement != nil {
			cards = append(cards, *l.Requirement)
		}
		if l.Intent != nil {
			cards = append(cards, *l.Intent)
		}
		if len(cards) > 0 {
			l.Goal = &Goal{Cards: cards}
		}
	}
	if l.Requirement == nil && l.Intent == nil && l.Goal != nil && len(l.Goal.Cards) > 0 {
		req := l.Goal.Cards[0]
		l.Requirement = &req
		if len(l.Goal.Cards) > 1 {
			it := l.Goal.Cards[1]
			l.Intent = &it
		}
	}
}

// LessonOutline 是课时大纲：场景骨架、验收文案与承接约束。
// 不含例子名物；带「（××随例子）」槽位的条目由例子填空改写。
// 原名 LessonBlueprint，兼容期保留别名，收口后删别名。
type LessonOutline struct {
	Scenes      []string `json:"scenes"`
	Criteria    []string `json:"criteria"`
	Constraints []string `json:"constraints,omitempty"`
}

// LessonBlueprint 是 LessonOutline 的旧名别名（已弃用，收口后删）。
type LessonBlueprint = LessonOutline

// Outline 是课程大纲：章与章内课时 ID 顺序。
// 存储实体主键 ID = courseId（一门课一份大纲）；课时 ID 是挂载锚点。
// 原名 Blueprint，兼容期保留别名，收口后删别名。
type Outline struct {
	ID       string    `json:"id"`
	Chapters []Chapter `json:"chapters"`
}

// Blueprint 是 Outline 的旧名别名（已弃用，收口后删）。
type Blueprint = Outline

// NormalizeLessonOutline 归一化课时大纲与旧字段（课时级 outline / blueprint），
// 只补缺的一侧、不改写已给的字段。
func NormalizeLessonOutline(l *Lesson) {
	if l == nil {
		return
	}
	if l.Outline == nil && l.Blueprint != nil {
		cp := *l.Blueprint
		l.Outline = &cp
	}
	if l.Blueprint == nil && l.Outline != nil {
		cp := *l.Outline
		l.Blueprint = &cp
	}
}

// NormalizeOutline 归一化课程大纲实体：只在大纲与旧蓝图别名之间保持一致（同实体，无需转换）。
// 保留此函数以便 handler 显式调用，与其余新旧字段归一化口径一致。
func NormalizeOutline(o *Outline) *Outline {
	if o == nil {
		return nil
	}
	cp := *o
	return &cp
}

// Chapter 是蓝图里的一章：章名与章内课时 ID 列表（按序）。
// 只存课时 ID，不复制课时数据；课时属于哪一章由蓝图决定。
type Chapter struct {
	Name    string   `json:"name"`
	Lessons []string `json:"lessons"`
}

// CaseLesson 是案例层一个课时的填空：课时标题与名物（原 ExampleLesson 新名）。
type CaseLesson struct {
	Title string   `json:"title,omitempty"`
	Fills []string `json:"fills"`
}

// ExampleLesson 是 CaseLesson 的旧名别名（已弃用，收口后删）。
type ExampleLesson = CaseLesson

// Case 是一个案例版本（教案输入，原 Example 新名）：贯穿作品与名物填空。
// 换案例只改这一层；它不反写大纲。
type Case struct {
	ID       string                 `json:"id"`
	CourseID string                 `json:"courseId"`
	Version  string                 `json:"version"`
	Label    string                 `json:"label"`
	WorkForm string                 `json:"workForm"`
	Lessons  map[string]*CaseLesson `json:"lessons"` // key：课时 ID
}

// Example 是 Case 的旧名别名（已弃用，收口后删）。
type Example = Case

// PlanChecks 是计划的结构守恒核对：输出条数/蓝图条数。
type PlanChecks struct {
	Scenes   string `json:"scenes"`
	Criteria string `json:"criteria"`
}

// LessonPlanLesson 是教案里的一个课时（原 PlanLesson 新名）：大纲与案例组装出的正式文本。
type LessonPlanLesson struct {
	LessonID string     `json:"lessonId"`
	Title    string     `json:"title"`
	Scenes   []string   `json:"scenes"`
	Criteria []string   `json:"criteria"`
	Checks   PlanChecks `json:"checks"`
}

// PlanLesson 是 LessonPlanLesson 的旧名别名（已弃用，收口后删）。
type PlanLesson = LessonPlanLesson

// LessonPlan 是教案实体（原 Plan 新名）：某门课在某个案例版本、某个范围下组装出的正式文本。
// 教案是派生物，不反写大纲；大纲或案例改了就重生成。
type LessonPlan struct {
	ID       string              `json:"id"`
	CourseID string              `json:"courseId"`
	Example  string              `json:"example"`
	Scope    string              `json:"scope"`
	Lessons  []*LessonPlanLesson `json:"lessons"`
}

// Plan 是 LessonPlan 的旧名别名（已弃用，收口后删）。
type Plan = LessonPlan
