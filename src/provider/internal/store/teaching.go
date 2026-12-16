package store

import "github.com/quanttide/qtcloud-course-provider/internal/domain"

// BlueprintStore 是课程蓝图的内存存储（主键 = courseId）。
type BlueprintStore struct {
	*BaseStore[domain.Blueprint]
}

func NewBlueprintStore() *BlueprintStore {
	return &BlueprintStore{BaseStore: NewBaseStore[domain.Blueprint]("bpr")}
}

func (s *BlueprintStore) Create(b *domain.Blueprint) *domain.Blueprint {
	s.mu.Lock()
	defer s.mu.Unlock()
	clone := *b
	clone.ID = s.nextID()
	s.data[clone.ID] = &clone
	return &clone
}

func (s *BlueprintStore) Update(b *domain.Blueprint) (*domain.Blueprint, bool) {
	s.mu.Lock()
	defer s.mu.Unlock()
	existing, ok := s.data[b.ID]
	if !ok {
		return nil, false
	}
	existing.Chapters = b.Chapters
	return existing, true
}

// ExampleStore 是例子版本的内存存储（主键 = courseId:version）。
type ExampleStore struct {
	*BaseStore[domain.Example]
}

func NewExampleStore() *ExampleStore {
	return &ExampleStore{BaseStore: NewBaseStore[domain.Example]("ex")}
}

func (s *ExampleStore) Create(e *domain.Example) *domain.Example {
	s.mu.Lock()
	defer s.mu.Unlock()
	clone := *e
	clone.ID = s.nextID()
	s.data[clone.ID] = &clone
	return &clone
}

func (s *ExampleStore) Update(e *domain.Example) (*domain.Example, bool) {
	s.mu.Lock()
	defer s.mu.Unlock()
	existing, ok := s.data[e.ID]
	if !ok {
		return nil, false
	}
	existing.CourseID = e.CourseID
	existing.Version = e.Version
	existing.Label = e.Label
	existing.WorkForm = e.WorkForm
	existing.Lessons = e.Lessons
	return existing, true
}

// PlanStore 是计划的内存存储（主键 = courseId:example:scope）。
type PlanStore struct {
	*BaseStore[domain.Plan]
}

func NewPlanStore() *PlanStore {
	return &PlanStore{BaseStore: NewBaseStore[domain.Plan]("plan")}
}

func (s *PlanStore) Create(p *domain.Plan) *domain.Plan {
	s.mu.Lock()
	defer s.mu.Unlock()
	clone := *p
	clone.ID = s.nextID()
	s.data[clone.ID] = &clone
	return &clone
}

func (s *PlanStore) Update(p *domain.Plan) (*domain.Plan, bool) {
	s.mu.Lock()
	defer s.mu.Unlock()
	existing, ok := s.data[p.ID]
	if !ok {
		return nil, false
	}
	existing.CourseID = p.CourseID
	existing.Example = p.Example
	existing.Scope = p.Scope
	existing.Lessons = p.Lessons
	return existing, true
}
