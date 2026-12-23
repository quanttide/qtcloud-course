package store

import (
	"fmt"
	"log"

	"github.com/quanttide/qtcloud-course-provider/internal/domain"
)

// LevelStore 是学年字典的存储（内存或对象存储快照，内建通用表能力）。
// ID 与字典 key 同值：构造时若表为空则初装六项（大一 … 研二）。
type LevelStore struct {
	*tableStore[domain.Level]
}

func NewLevelStore() *LevelStore {
	return newLevelStore(newSnapshotStorage(nil))
}

func NewOSSLevelStore(backend Store) (*LevelStore, error) {
	if backend == nil {
		return nil, fmt.Errorf("oss store levels: backend is nil")
	}
	return newLevelStore(newSnapshotStorage(backend)), nil
}

func newLevelStore(st *snapshotStorage) *LevelStore {
	ls := &LevelStore{tableStore: newTableStore[domain.Level](st, "lev", "levels")}
	ls.seedDefaults()
	return ls
}

// seedDefaults 初装学年字典：表为空时写入默认六项（幂等）。
func (s *LevelStore) seedDefaults() {
	if len(s.List()) > 0 {
		return
	}
	for _, item := range domain.DefaultLevels() {
		level := item
		if s.CreateLevel(&level) == nil {
			log.Printf("store levels: 初装学年字典 %s 失败", level.Key)
		}
	}
}

// CreateLevel 以 key 为主键写入字典项（ID = Key）；key 已存在时返回 nil。
func (s *LevelStore) CreateLevel(v *domain.Level) *domain.Level {
	v.ID = v.Key
	s.mu.Lock()
	defer s.mu.Unlock()
	if _, err := s.col.Get(v.Key); err == nil {
		return nil
	}
	out, err := s.putLocked(v.Key, v)
	if err != nil {
		log.Printf("store %s: create %s failed: %v", s.collection, v.Key, err)
		return nil
	}
	return out
}
