package store

import (
	"fmt"

	"github.com/quanttide/qtcloud-course-provider/internal/domain"
)

// CourseStore 是 Course 的存储（内存或对象存储快照，内建通用表能力）。
type CourseStore struct {
	*tableStore[domain.Course]
}

func NewCourseStore() *CourseStore {
	return newCourseStore(newSnapshotStorage(nil))
}

func NewOSSCourseStore(backend Store) (*CourseStore, error) {
	if backend == nil {
		return nil, fmt.Errorf("oss store courses: backend is nil")
	}
	return newCourseStore(newSnapshotStorage(backend)), nil
}

func newCourseStore(st *snapshotStorage) *CourseStore {
	return &CourseStore{tableStore: newTableStore[domain.Course](st, "cour", "courses")}
}
