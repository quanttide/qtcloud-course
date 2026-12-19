package store

import (
	"fmt"

	"github.com/quanttide/qtcloud-course-provider/internal/domain"
)

// CriterionStore 是 Criterion（验收标准）的存储。
// id 学习云直连，description 为课程侧事实源；无 slug（title 即标准名称）。
type CriterionStore struct {
	*tableStore[domain.Criterion]
}

func NewCriterionStore() *CriterionStore {
	return newCriterionStore(newSnapshotStorage(nil))
}

func NewOSSCriterionStore(backend Store) (*CriterionStore, error) {
	if backend == nil {
		return nil, fmt.Errorf("oss store criteria: backend is nil")
	}
	return newCriterionStore(newSnapshotStorage(backend)), nil
}

func newCriterionStore(st *snapshotStorage) *CriterionStore {
	return &CriterionStore{tableStore: newTableStore[domain.Criterion](st, "cri", "criteria")}
}
