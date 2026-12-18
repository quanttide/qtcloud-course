// Package domain 定义课程领域的核心数据模型。
//
// 模型单一事实源在 quanttide-course-toolkit（packages/go），
// 本包复用其 Scene / Criterion 等类型与字段口径；
// Course 与 Lesson 在 toolkit 字段之上扩展教学层字段：
// 需求（Requirement）、意图（Intent）与蓝图（Blueprint）——见课程域规格 alpha.4。
package domain

import course "github.com/quanttide/quanttide-course-toolkit/packages/go/pkg"

// Course 是课程，教学单元。学员端目录直接展示课程。
// 需求与意图是课程字段，随课程实体读写（不单设端点）。
type Course struct {
	ID          string `json:"id"`
	Title       string `json:"title"`
	Name        string `json:"name"`
	Level       string `json:"level"`
	Description string `json:"description"`
	// Online 是课堂货架上架开关：true 才下发到课堂。
	Online      bool         `json:"online"`
	Requirement *Requirement `json:"requirement,omitempty"`
	Intent      *Intent      `json:"intent,omitempty"`
}

// Lesson 是课时，教学内容的最小组织单元。归属课程。
// 课时需求、课时意图与课时蓝图是课时字段，随课时读写（不单设端点）。
type Lesson struct {
	Title    string `json:"title"`
	ID       string `json:"id,omitempty"`
	CourseID string `json:"courseId"`
	Content  string `json:"content"`
	// Status 是课时上架开关：draft（默认，未上架）/ published（上架）。
	Status      string           `json:"status,omitempty"`
	Requirement *Card            `json:"requirement,omitempty"`
	Intent      *Card            `json:"intent,omitempty"`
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
