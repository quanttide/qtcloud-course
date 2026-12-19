package store

import (
	"fmt"
	"log"

	"github.com/quanttide/qtcloud-course-provider/internal/domain"
)

// SceneStore 是 Scene 的存储。
type SceneStore struct {
	*tableStore[domain.Scene]
}

func NewSceneStore() *SceneStore {
	return newSceneStore(newSnapshotStorage(nil), "scene")
}

func NewOSSSceneStore(backend Store) (*SceneStore, error) {
	if backend == nil {
		return nil, fmt.Errorf("oss store scenes: backend is nil")
	}
	return newSceneStore(newSnapshotStorage(backend), "scen"), nil
}

func newSceneStore(st *snapshotStorage, prefix string) *SceneStore {
	return &SceneStore{tableStore: newTableStore[domain.Scene](st, prefix, "scenes")}
}

// Create 新建场景：生成 ID、slug，并初始化 Choices 为空切片。
func (s *SceneStore) Create(sc *domain.Scene) *domain.Scene {
	s.mu.Lock()
	defer s.mu.Unlock()
	id, err := s.nextIDLocked()
	if err != nil {
		log.Printf("store scenes: create rejected (load failed): %v", err)
		return nil
	}
	clone := *sc
	clone.ID = id
	clone.Slug = domain.MakeSlug(clone.Title, id)
	if clone.Choices == nil {
		clone.Choices = []domain.Choice{}
	}
	out, err := s.putLocked(id, &clone)
	if err != nil {
		log.Printf("store scenes: create failed: %v", err)
		return nil
	}
	return out
}

func (s *SceneStore) ListByLesson(lessonID string) []*domain.Scene {
	return s.ListWhere("lessonId", lessonID)
}
