package store

import (
	"fmt"

	"github.com/quanttide/qtcloud-course-provider/internal/domain"
)

// LessonStore 是 Lesson 的存储（内存或对象存储快照，内建通用表能力）。
type LessonStore struct {
	*tableStore[domain.Lesson]
}

func NewLessonStore() *LessonStore {
	return newLessonStore(newSnapshotStorage(nil))
}

func NewOSSLessonStore(backend Store) (*LessonStore, error) {
	if backend == nil {
		return nil, fmt.Errorf("oss store lessons: backend is nil")
	}
	return newLessonStore(newSnapshotStorage(backend)), nil
}

func newLessonStore(st *snapshotStorage) *LessonStore {
	return &LessonStore{tableStore: newTableStore[domain.Lesson](st, "less", "lessons")}
}
