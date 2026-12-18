package store

import "github.com/quanttide/qtcloud-course-provider/internal/domain"

// LessonStore 是 Lesson 的内存存储。
type LessonStore struct {
	*BaseStore[domain.Lesson]
}

func NewLessonStore() *LessonStore {
	return &LessonStore{BaseStore: NewBaseStore[domain.Lesson]("less")}
}

func (s *LessonStore) Create(l *domain.Lesson) *domain.Lesson {
	s.mu.Lock()
	defer s.mu.Unlock()
	clone := *l
	clone.ID = s.nextID()
	s.data[clone.ID] = &clone
	return &clone
}

func (s *LessonStore) Update(l *domain.Lesson) (*domain.Lesson, bool) {
	s.mu.Lock()
	defer s.mu.Unlock()
	existing, ok := s.data[l.ID]
	if !ok {
		return nil, false
	}
	existing.Title = l.Title
	existing.CourseID = l.CourseID
	existing.Content = l.Content
	existing.Status = l.Status
	existing.LiteID = l.LiteID
	existing.Description = l.Description
	existing.Kicker = l.Kicker
	existing.Phase = l.Phase
	existing.Lede = l.Lede
	existing.Steps = l.Steps
	existing.Tip = l.Tip
	existing.Foot = l.Foot
	existing.Type = l.Type
	existing.Duration = l.Duration
	existing.Requirement = l.Requirement
	existing.Intent = l.Intent
	existing.Blueprint = l.Blueprint
	return existing, true
}
