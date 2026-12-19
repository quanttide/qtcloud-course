package store

// 快照存储适配器：把「每表一个对象（{table}.json，全量实体 JSON 数组）」的旧持久化
// 格式接到 core repo.Collection 的集合面接口上，数据形状与对象键不变。

import (
	"context"
	"encoding/json"
	"errors"
	"fmt"
	"sort"
	"sync"
	"time"

	corestorage "github.com/quanttide/quanttide-core-toolkit/packages/go/pkg/storage"
)

const snapshotCacheTTL = 60 * time.Second

// snapshotStorage 实现 core repo.Storage（集合面 List/Get/Put/Delete）。
// backend 为空时纯内存；非空时懒加载每表快照，写后全量覆盖回对象存储。
type snapshotStorage struct {
	mu      sync.Mutex
	backend Store
	tables  map[string]*snapshotTable
}

type snapshotTable struct {
	loaded   bool
	loadedAt time.Time
	data     map[string]json.RawMessage
}

func newSnapshotStorage(backend Store) *snapshotStorage {
	return &snapshotStorage{backend: backend, tables: make(map[string]*snapshotTable)}
}

// table 取某集合的缓存；backend 非空时按 TTL 刷新。调用方须持 s.mu。
func (s *snapshotStorage) table(collection string) (*snapshotTable, error) {
	t := s.tables[collection]
	if t == nil {
		t = &snapshotTable{data: make(map[string]json.RawMessage)}
		s.tables[collection] = t
	}
	if s.backend == nil {
		t.loaded = true
		return t, nil
	}
	if t.loaded && time.Since(t.loadedAt) < snapshotCacheTTL {
		return t, nil
	}
	raw, err := s.backend.Get(context.Background(), collection+".json")
	if err != nil {
		if errors.Is(err, ErrNotFound) {
			t.data = make(map[string]json.RawMessage)
			t.loaded = true
			t.loadedAt = time.Now()
			return t, nil
		}
		return nil, fmt.Errorf("store: load %s: %w", collection+".json", err)
	}
	var items []json.RawMessage
	if err := json.Unmarshal(raw, &items); err != nil {
		return nil, fmt.Errorf("store: parse %s: %w", collection+".json", err)
	}
	data := make(map[string]json.RawMessage, len(items))
	for _, item := range items {
		id := rawID(item)
		if id == "" {
			return nil, fmt.Errorf("store: %s entity missing id", collection)
		}
		data[id] = item
	}
	t.data = data
	t.loaded = true
	t.loadedAt = time.Now()
	return t, nil
}

func rawID(raw []byte) string {
	var m struct {
		ID string `json:"id"`
	}
	_ = json.Unmarshal(raw, &m)
	return m.ID
}

func (s *snapshotStorage) List(collection string) ([]byte, error) {
	s.mu.Lock()
	defer s.mu.Unlock()
	t, err := s.table(collection)
	if err != nil {
		return nil, err
	}
	ids := make([]string, 0, len(t.data))
	for id := range t.data {
		ids = append(ids, id)
	}
	sort.Strings(ids)
	items := make([]json.RawMessage, 0, len(ids))
	for _, id := range ids {
		items = append(items, t.data[id])
	}
	return json.Marshal(items)
}

func (s *snapshotStorage) Get(collection, id string) ([]byte, error) {
	s.mu.Lock()
	defer s.mu.Unlock()
	t, err := s.table(collection)
	if err != nil {
		return nil, err
	}
	raw, ok := t.data[id]
	if !ok {
		return nil, fmt.Errorf("store: %s/%s: %w", collection, id, corestorage.ErrNotFound)
	}
	return raw, nil
}

func (s *snapshotStorage) Put(collection, id string, data []byte) error {
	s.mu.Lock()
	defer s.mu.Unlock()
	t, err := s.table(collection)
	if err != nil {
		return err
	}
	if !json.Valid(data) {
		return fmt.Errorf("store: %s/%s: 记录不是合法 JSON", collection, id)
	}
	old, had := t.data[id]
	t.data[id] = append([]byte(nil), data...)
	if err := s.persist(collection, t); err != nil {
		if had {
			t.data[id] = old
		} else {
			delete(t.data, id)
		}
		return err
	}
	return nil
}

func (s *snapshotStorage) Delete(collection, id string) error {
	s.mu.Lock()
	defer s.mu.Unlock()
	t, err := s.table(collection)
	if err != nil {
		return err
	}
	old, ok := t.data[id]
	if !ok {
		return fmt.Errorf("store: %s/%s: %w", collection, id, corestorage.ErrNotFound)
	}
	delete(t.data, id)
	if err := s.persist(collection, t); err != nil {
		t.data[id] = old
		return err
	}
	return nil
}

// persist 写回全量快照（按 ID 排序保证确定性）。调用方须持 s.mu。
func (s *snapshotStorage) persist(collection string, t *snapshotTable) error {
	if s.backend == nil {
		return nil
	}
	ids := make([]string, 0, len(t.data))
	for id := range t.data {
		ids = append(ids, id)
	}
	sort.Strings(ids)
	items := make([]json.RawMessage, 0, len(ids))
	for _, id := range ids {
		items = append(items, t.data[id])
	}
	raw, err := json.Marshal(items)
	if err != nil {
		return fmt.Errorf("store: marshal %s: %w", collection, err)
	}
	if err := s.backend.Put(context.Background(), collection+".json", raw); err != nil {
		return fmt.Errorf("store: persist %s: %w", collection, err)
	}
	t.loadedAt = time.Now()
	return nil
}
