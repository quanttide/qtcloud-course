// 存储接口：handler 依赖接口而非具体类型（内存/OSS 实现可互换）。
package handler

import "github.com/quanttide/qtcloud-course-provider/internal/domain"

// CRUDStore 是泛型处理器所需的存储接口（内存与 OSS 域存储均具备）。
type CRUDStore[T any] interface {
	List() []*T
	Get(string) (*T, bool)
	Create(*T) *T
	Update(*T) (*T, bool)
	Delete(string) bool
	Restore(*T) bool
	ETag() string
}

// NameChecker 提供 name 重复校验。
type NameChecker[T any] interface {
	NameExists(name string, getName func(*T) string) bool
}

// CourseStorer 是 CourseHandler 所需存储。
type CourseStorer interface {
	CRUDStore[domain.Course]
	NameExists(name string, getName func(*domain.Course) string) bool
}

// LevelStorer 是 LevelHandler 与课程引用校验所需存储（ID = 字典 key）。
type LevelStorer interface {
	CRUDStore[domain.Level]
	CreateLevel(*domain.Level) *domain.Level
}

// LessonStorer 是 LessonHandler 所需存储。
type LessonStorer interface {
	CRUDStore[domain.Lesson]
	NameExists(name string, getName func(*domain.Lesson) string) bool
	ListWhere(field, value string) []*domain.Lesson
}

// SceneStorer 是 SceneHandler 所需存储。
type SceneStorer interface {
	CRUDStore[domain.Scene]
	ListWhere(field, value string) []*domain.Scene
}

// CriterionStorer 是 CriterionHandler 所需存储。
type CriterionStorer interface {
	CRUDStore[domain.Criterion]
	NameExists(name string, getName func(*domain.Criterion) string) bool
	ListWhere(field, value string) []*domain.Criterion
}

// BlueprintStorer 是 BlueprintHandler 所需存储（主键 = courseId）。
type BlueprintStorer interface {
	CRUDStore[domain.Blueprint]
	SetID(*domain.Blueprint, string)
}

// ExampleStorer 是 ExampleHandler 所需存储（主键 = courseId:version）。
type ExampleStorer interface {
	CRUDStore[domain.Example]
	ListWhere(field, value string) []*domain.Example
	SetID(*domain.Example, string)
}

// PlanStorer 是 PlanHandler 所需存储（主键 = courseId:example:scope）。
type PlanStorer interface {
	CRUDStore[domain.Plan]
	ListWhere(field, value string) []*domain.Plan
	SetID(*domain.Plan, string)
}
