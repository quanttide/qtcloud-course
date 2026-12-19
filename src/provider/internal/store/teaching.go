package store

import (
	"fmt"

	"github.com/quanttide/qtcloud-course-provider/internal/domain"
)

// BlueprintStore 是课程蓝图（主键 = courseId）的存储。
type BlueprintStore struct {
	*tableStore[domain.Blueprint]
}

func NewBlueprintStore() *BlueprintStore {
	return newBlueprintStore(newSnapshotStorage(nil))
}

func NewOSSBlueprintStore(backend Store) (*BlueprintStore, error) {
	if backend == nil {
		return nil, fmt.Errorf("oss store blueprints: backend is nil")
	}
	return newBlueprintStore(newSnapshotStorage(backend)), nil
}

func newBlueprintStore(st *snapshotStorage) *BlueprintStore {
	return &BlueprintStore{tableStore: newTableStore[domain.Blueprint](st, "bpr", "blueprints")}
}

// ExampleStore 是例子版本（主键 = courseId:version）的存储。
type ExampleStore struct {
	*tableStore[domain.Example]
}

func NewExampleStore() *ExampleStore {
	return newExampleStore(newSnapshotStorage(nil))
}

func NewOSSExampleStore(backend Store) (*ExampleStore, error) {
	if backend == nil {
		return nil, fmt.Errorf("oss store examples: backend is nil")
	}
	return newExampleStore(newSnapshotStorage(backend)), nil
}

func newExampleStore(st *snapshotStorage) *ExampleStore {
	return &ExampleStore{tableStore: newTableStore[domain.Example](st, "ex", "examples")}
}

// PlanStore 是计划（主键 = courseId:example:scope）的存储。
type PlanStore struct {
	*tableStore[domain.Plan]
}

func NewPlanStore() *PlanStore {
	return newPlanStore(newSnapshotStorage(nil))
}

func NewOSSPlanStore(backend Store) (*PlanStore, error) {
	if backend == nil {
		return nil, fmt.Errorf("oss store plans: backend is nil")
	}
	return newPlanStore(newSnapshotStorage(backend)), nil
}

func newPlanStore(st *snapshotStorage) *PlanStore {
	return &PlanStore{tableStore: newTableStore[domain.Plan](st, "plan", "plans")}
}
