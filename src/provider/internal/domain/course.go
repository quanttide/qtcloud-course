// Package domain 定义课程领域的核心数据模型。
//
// 模型单一事实源在 quanttide-course-toolkit（packages/go），
// 本包复用其 Scene / Criterion 等类型与字段口径；
// Course 与 Lesson 在 toolkit 字段之上扩展教学层字段：
// 需求（Requirement）、意图（Intent）与蓝图（Blueprint）——见课程域规格 alpha.4。
package domain

import (
	"encoding/json"

	course "github.com/quanttide/quanttide-course-toolkit/packages/go/pkg"
)

// Course 是课程，教学单元。学员端目录直接展示课程。
// 需求与意图是课程字段，随课程实体读写（不单设端点）。
type Course struct {
	ID    string `json:"id"`
	Title string `json:"title"`
	Name  string `json:"name"`
	// Level 是学年字典 key（见 Level），空表示未指定学年。
	Level       string `json:"level"`
	Description string `json:"description"`
	// Online 是课堂货架上架开关：true 才下发到课堂。
	Online bool `json:"online"`
	// 展示与编排元数据（原 qtclass 侧车 course-meta，现归课程实体）：
	// 图标/徽章、学员画像、Lite 模块文案与 Studio 阶段编排。
	Icon       string        `json:"icon,omitempty"`
	Badge      string        `json:"badge,omitempty"`
	BadgeClass string        `json:"badgeClass,omitempty"`
	Audience   string        `json:"audience,omitempty"`
	Modules    []string      `json:"modules,omitempty"`
	Stages     []CourseStage `json:"stages,omitempty"`
	// Requirement / Intent 是旧字段（已弃用，收口后删）；写读双通见 NormalizeCourseGoal。
	Requirement *Requirement `json:"requirement,omitempty"`
	Intent      *Intent      `json:"intent,omitempty"`
	Goal        *Goal        `json:"goal,omitempty"`
	// 课程详情页示例（展示投影，原 qtclass 侧车 examples 归位课程实体）：
	// 随课程实体读写，/content 装配时补上 course 键下发。
	Examples []CourseExample `json:"examples,omitempty"`
}

// CourseExample 是课程详情页的示例条目（展示投影）：标题、动作、链接与说明。
type CourseExample struct {
	Title  string `json:"title"`
	Action string `json:"action"`
	URL    string `json:"url"`
	Note   string `json:"note"`
}

// CourseStage 是课程在 Studio / Lite 中的阶段编排：阶段标识、名称与按序课时 ID。
type CourseStage struct {
	ID        string   `json:"id"`
	Name      string   `json:"name"`
	LessonIDs []string `json:"lessonIds"`
}

// Lesson 是课时，教学内容的最小组织单元。归属课程。
// 课时需求、课时意图与课时蓝图是课时字段，随课时读写（不单设端点）。
type Lesson struct {
	Title    string `json:"title"`
	ID       string `json:"id,omitempty"`
	CourseID string `json:"courseId"`
	Content  string `json:"content"`
	// Status 是课时上架开关：draft（默认，未上架）/ published（上架）。
	Status string `json:"status,omitempty"`
	// 展示投影（原 qtclass 侧车 lesson-display，现归课时实体）：
	// liteId 兼容旧 Lite 深链，steps 为课堂侧分步块结构。
	LiteID      string          `json:"liteId,omitempty"`
	Description string          `json:"description,omitempty"`
	Kicker      string          `json:"kicker,omitempty"`
	Phase       string          `json:"phase,omitempty"`
	Lede        string          `json:"lede,omitempty"`
	Steps       json.RawMessage `json:"steps,omitempty"`
	Tip         string          `json:"tip,omitempty"`
	Foot        string          `json:"foot,omitempty"`
	Type        string          `json:"type,omitempty"`
	Duration    string          `json:"duration,omitempty"`
	// Requirement / Intent 是旧字段（已弃用，收口后删）；写读双通见 NormalizeLessonGoal。
	Requirement *Card            `json:"requirement,omitempty"`
	Intent      *Card            `json:"intent,omitempty"`
	Goal        *Goal            `json:"goal,omitempty"`
	Blueprint   *LessonBlueprint `json:"blueprint,omitempty"`
}

// 课时上架状态取值。
const (
	LessonStatusDraft     = "draft"
	LessonStatusPublished = "published"
)

type (
	// Scene 是视频片段，互动课时的基本单元。
	Scene = course.Scene
	// Criterion 是验收标准：课程研发阶段定义，跨领域对接的原子单元。
	// 学习云完成记录的 criterion_id 直指本实体 ID。
	Criterion = course.Criterion
	// Step 是场景内的操作步骤。
	Step = course.Step
	// Choice 是场景内的分支选项，用户选择后跳转到目标场景。
	Choice = course.Choice
	// Fallback 是场景做不下去时的救援方案。
	Fallback = course.Fallback
)
