package store

import "github.com/quanttide/qtcloud-course-provider/internal/domain"

// CourseStore 是 Course 的内存存储。
type CourseStore struct {
	*BaseStore[domain.Course]
}

func NewCourseStore() *CourseStore {
	return &CourseStore{BaseStore: NewBaseStore[domain.Course]("cour")}
}

func (s *CourseStore) Create(c *domain.Course) *domain.Course {
	s.mu.Lock()
	defer s.mu.Unlock()
	clone := *c
	clone.ID = s.nextID()
	s.data[clone.ID] = &clone
	return &clone
}

func (s *CourseStore) Update(c *domain.Course) (*domain.Course, bool) {
	s.mu.Lock()
	defer s.mu.Unlock()
	existing, ok := s.data[c.ID]
	if !ok {
		return nil, false
	}
	existing.Title = c.Title
	existing.Name = c.Name
	existing.Level = c.Level
	existing.Description = c.Description
	existing.Online = c.Online
	existing.Icon = c.Icon
	existing.Badge = c.Badge
	existing.BadgeClass = c.BadgeClass
	existing.Difficulty = c.Difficulty
	existing.Audience = c.Audience
	existing.Modules = c.Modules
	existing.Stages = c.Stages
	existing.Requirement = c.Requirement
	existing.Intent = c.Intent
	return existing, true
}
