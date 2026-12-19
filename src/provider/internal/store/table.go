package store

// tableStore 是基于核心 repo.Collection 的泛型表存储，替代旧的 BaseStore 内存骨架。
// 领域存储嵌入它，获得列表/读写/ETag/按字段过滤等通用能力；领域特有的创建与
// 查询方法留在各自的领域存储里。

import (
	"crypto/sha256"
	"encoding/hex"
	"encoding/json"
	"errors"
	"fmt"
	"log"
	"reflect"
	"sort"
	"strconv"
	"strings"
	"sync"

	"github.com/quanttide/quanttide-core-toolkit/packages/go/pkg/repo"
	corestorage "github.com/quanttide/quanttide-core-toolkit/packages/go/pkg/storage"
)

type tableStore[T any] struct {
	mu         sync.Mutex
	col        *repo.Collection[T]
	collection string
	prefix     string
	seq        int
}

func newTableStore[T any](st repo.Storage, prefix, collection string) *tableStore[T] {
	return &tableStore[T]{
		col:        repo.NewCollection[T](st, collection),
		collection: collection,
		prefix:     prefix,
	}
}

// List 返回全部实体；读失败时回空列表（下次操作重试）。
func (s *tableStore[T]) List() []*T {
	rows, err := s.col.List()
	if err != nil {
		log.Printf("store %s: list failed: %v", s.collection, err)
		return []*T{}
	}
	return rows
}

// Get 按 ID 查找实体。
func (s *tableStore[T]) Get(id string) (*T, bool) {
	v, err := s.col.Get(id)
	if err != nil {
		if !errors.Is(err, corestorage.ErrNotFound) {
			log.Printf("store %s: get %s failed: %v", s.collection, id, err)
		}
		return nil, false
	}
	return v, true
}

// Create 生成下一个前缀 ID 并写入实体。
func (s *tableStore[T]) Create(v *T) *T {
	s.mu.Lock()
	defer s.mu.Unlock()
	id, err := s.nextIDLocked()
	if err != nil {
		log.Printf("store %s: create rejected (load failed): %v", s.collection, err)
		return nil
	}
	out, err := s.putLocked(id, v)
	if err != nil {
		log.Printf("store %s: create failed: %v", s.collection, err)
		return nil
	}
	return out
}

// nextIDLocked 生成下一个自增 ID（首次按现有记录的数字后缀续号）。
func (s *tableStore[T]) nextIDLocked() (string, error) {
	if s.seq == 0 {
		rows, err := s.col.List()
		if err != nil {
			return "", err
		}
		max := 0
		for _, r := range rows {
			if n, ok := numericSuffix(idOf(r)); ok && n > max {
				max = n
			}
		}
		s.seq = max + 1
	}
	id := fmt.Sprintf("%s-%d", s.prefix, s.seq)
	s.seq++
	return id, nil
}

// putLocked 按 ID 写入并回读带 ID 的副本。
func (s *tableStore[T]) putLocked(id string, v *T) (*T, error) {
	if err := s.col.Put(id, v); err != nil {
		return nil, err
	}
	return s.col.Get(id)
}

// Update 覆盖已存在实体（保留路由传入的 ID）。
func (s *tableStore[T]) Update(v *T) (*T, bool) {
	s.mu.Lock()
	defer s.mu.Unlock()
	id := idOf(v)
	if id == "" {
		return nil, false
	}
	updated, err := s.col.Update(id, v)
	if err != nil {
		if !errors.Is(err, corestorage.ErrNotFound) {
			log.Printf("store %s: update %s failed: %v", s.collection, id, err)
		}
		return nil, false
	}
	return updated, true
}

// Delete 按 ID 删除实体。
func (s *tableStore[T]) Delete(id string) bool {
	s.mu.Lock()
	defer s.mu.Unlock()
	if err := s.col.Delete(id); err != nil {
		if !errors.Is(err, corestorage.ErrNotFound) {
			log.Printf("store %s: delete %s failed: %v", s.collection, id, err)
		}
		return false
	}
	return true
}

// Restore 把已删除的记录按原 ID 放回（级联删除失败时回滚用）。
func (s *tableStore[T]) Restore(v *T) bool {
	if v == nil {
		return false
	}
	id := idOf(v)
	if id == "" {
		return false
	}
	s.mu.Lock()
	defer s.mu.Unlock()
	if err := s.col.Put(id, v); err != nil {
		log.Printf("store %s: restore %s failed: %v", s.collection, id, err)
		return false
	}
	return true
}

// SetID 改写实体 ID 并迁移存储 key（seed 固定 ID 用）。
func (s *tableStore[T]) SetID(v *T, newID string) {
	s.mu.Lock()
	defer s.mu.Unlock()
	oldID := idOf(v)
	rv := reflect.ValueOf(v).Elem()
	if f := rv.FieldByName("ID"); f.IsValid() && f.CanSet() && f.Kind() == reflect.String {
		f.SetString(newID)
	}
	if oldID != "" && oldID != newID {
		_ = s.col.Delete(oldID)
	}
	if _, err := s.putLocked(newID, v); err != nil {
		log.Printf("store %s: set id %s failed: %v", s.collection, newID, err)
	}
}

// ETag 返回当前表快照（按 ID 排序的全量实体 JSON）的 SHA-256。
func (s *tableStore[T]) ETag() string {
	rows, err := s.col.List()
	if err != nil {
		return ""
	}
	sort.SliceStable(rows, func(i, j int) bool { return idOf(rows[i]) < idOf(rows[j]) })
	h := sha256.New()
	for _, r := range rows {
		raw, _ := json.Marshal(r)
		h.Write([]byte(idOf(r)))
		h.Write([]byte{0})
		h.Write(raw)
	}
	return `"` + hex.EncodeToString(h.Sum(nil)) + `"`
}

// NameExists 检查 name 是否已被占用。
func (s *tableStore[T]) NameExists(name string, getName func(*T) string) bool {
	rows, err := s.col.List()
	if err != nil {
		return false
	}
	for _, r := range rows {
		if getName(r) == name {
			return true
		}
	}
	return false
}

// ListWhere 按 JSON 字段过滤（如 ListWhere("courseId", "cour-1")）。
func (s *tableStore[T]) ListWhere(field, value string) []*T {
	rows, err := s.col.List()
	if err != nil {
		return []*T{}
	}
	var out []*T
	for _, r := range rows {
		raw, _ := json.Marshal(r)
		var m map[string]any
		if json.Unmarshal(raw, &m) == nil {
			if got, ok := m[field].(string); ok && got == value {
				out = append(out, r)
			}
		}
	}
	return out
}

// idOf 通过 JSON 提取 ID（domain 类型均含 id 字段）。
func idOf[T any](v *T) string {
	raw, _ := json.Marshal(v)
	var m map[string]any
	if json.Unmarshal(raw, &m) == nil {
		if id, ok := m["id"].(string); ok {
			return id
		}
	}
	return ""
}

// numericSuffix 提取 ID 的数字后缀（如 "prog-12" → 12）。
func numericSuffix(id string) (int, bool) {
	idx := strings.LastIndex(id, "-")
	if idx < 0 || idx == len(id)-1 {
		return 0, false
	}
	n, err := strconv.Atoi(id[idx+1:])
	if err != nil {
		return 0, false
	}
	return n, true
}
