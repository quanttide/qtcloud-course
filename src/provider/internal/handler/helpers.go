package handler

import (
	"crypto/sha256"
	"encoding/hex"
	"encoding/json"
	"net/http"
	"sort"
	"strconv"
	"strings"

	"github.com/quanttide/qtcloud-course-provider/internal/domain"
)

// writeJSON 写入 JSON 响应。
func writeJSON(w http.ResponseWriter, status int, v any) {
	w.Header().Set("Content-Type", "application/json")
	w.WriteHeader(status)
	json.NewEncoder(w).Encode(v)
}

// markDeprecated 给旧名路由的响应加 Deprecation 头（旧字段 / 旧路由行为不变、不删，
// 到 0.4.0 收口时连同旧名一起删）。新名路由不加这个头。
func markDeprecated(w http.ResponseWriter) {
	w.Header().Set("Deprecation", "true")
}

// setETag 写入当前表快照的 ETag（背后整份对象的哈希）。
func setETag(w http.ResponseWriter, etag string) {
	if etag != "" {
		w.Header().Set("ETag", etag)
	}
}

// requireIfMatch 校验乐观并发护栏：请求未带 If-Match 或为 "*" 时直接覆盖（
// 与 ossutil --force 同口径）；带了但与当前快照不一致时回 412。
func requireIfMatch(w http.ResponseWriter, r *http.Request, etag string) bool {
	im := r.Header.Get("If-Match")
	if im == "" || im == "*" {
		return true
	}
	if im != etag {
		writeJSON(w, http.StatusPreconditionFailed, map[string]string{"error": "etag mismatch"})
		return false
	}
	return true
}

// sortedByID 按 ID 升序返回列表。
//
// 课程与课时的顺序事实源是 ID：自增 ID（less-2、less-10）按数值比较，
// 固定 slug ID（prod）按字典序，读取方据此拿到确定顺序，不再各自重排。
// nil 切片转成空数组，避免 JSON 出 null。
func sortedByID[T any](items []*T) []*T {
	out := items
	if out == nil {
		out = []*T{}
	}
	sort.SliceStable(out, func(i, j int) bool {
		return compareIDs(idOf(out[i]), idOf(out[j])) < 0
	})
	return out
}

// idOf 通过 JSON 取 id（泛型无法直接取字段，与 store 层同一手法）。
func idOf[T any](v *T) string {
	raw, err := json.Marshal(v)
	if err != nil {
		return ""
	}
	var m map[string]any
	if json.Unmarshal(raw, &m) != nil {
		return ""
	}
	id, _ := m["id"].(string)
	return id
}

// compareIDs 比较两个 ID：同前缀且后缀为数字时按数值大小，否则按字典序。
func compareIDs(a, b string) int {
	pa, na, oka := numericSuffix(a)
	pb, nb, okb := numericSuffix(b)
	if oka && okb && pa == pb {
		switch {
		case na < nb:
			return -1
		case na > nb:
			return 1
		}
		return 0
	}
	return strings.Compare(a, b)
}

// numericSuffix 把 less-12 拆成 ("less-", 12, true)；无数字后缀返回 ok=false。
func numericSuffix(id string) (prefix string, n int, ok bool) {
	i := strings.LastIndexByte(id, '-')
	if i < 0 || i == len(id)-1 {
		return "", 0, false
	}
	suffix := id[i+1:]
	for j := 0; j < len(suffix); j++ {
		if suffix[j] < '0' || suffix[j] > '9' {
			return "", 0, false
		}
	}
	v, err := strconv.Atoi(suffix)
	if err != nil {
		return "", 0, false
	}
	return id[:i+1], v, true
}

// combineETags 把几张表的快照 ETag 折成一个合法 entity-tag。
// 直接把两个带引号的 ETag 拼起来会得到 "a""b" 这种非法值，所以再哈希一层。
func combineETags(etags ...string) string {
	h := sha256.New()
	for _, e := range etags {
		h.Write([]byte(e))
		h.Write([]byte{0})
	}
	return `"` + hex.EncodeToString(h.Sum(nil)) + `"`
}

// sortedLessons 按课程蓝图摊平的课时顺序排：先按课程分组（课时不跨课混排），
// 组内按蓝图位置（章序 + 章内序）；蓝图未列出的课时排末尾、按 ID 兜底；
// 课程没有蓝图时整门按 ID（与建课时顺序一致）。
// nil 切片转成空数组，避免 JSON 出 null。
// normalizeCourseCopy 返回归一化后的课程浅拷贝（不改存储对象）。
func normalizeCourseCopy(c *domain.Course) *domain.Course {
	if c == nil {
		return nil
	}
	cc := *c
	domain.NormalizeCourseGoal(&cc)
	return &cc
}

// normalizeCourseCopies 批量归一化课程浅拷贝，不改存储对象。
func normalizeCourseCopies(items []*domain.Course) []*domain.Course {
	out := make([]*domain.Course, 0, len(items))
	for _, c := range items {
		if c == nil {
			continue
		}
		out = append(out, normalizeCourseCopy(c))
	}
	return out
}

// normalizeLessonCopy 返回归一化后的课时浅拷贝（不改存储对象）。
func normalizeLessonCopy(l *domain.Lesson) *domain.Lesson {
	if l == nil {
		return nil
	}
	ll := *l
	domain.NormalizeLessonGoal(&ll)
	domain.NormalizeLessonOutline(&ll)
	return &ll
}

// normalizeLessonCopies 批量归一化课时浅拷贝，不改存储对象。
func normalizeLessonCopies(items []*domain.Lesson) []*domain.Lesson {
	out := make([]*domain.Lesson, 0, len(items))
	for _, l := range items {
		if l == nil {
			continue
		}
		out = append(out, normalizeLessonCopy(l))
	}
	return out
}

// normalizeSceneCopy 返回归一化后的场景 / 环节浅拷贝（不改存储对象）。
func normalizeSceneCopy(sc *domain.Scene) *domain.Scene {
	if sc == nil {
		return nil
	}
	cp := *sc
	if sc.Choices != nil {
		cp.Choices = append([]domain.Choice(nil), sc.Choices...)
	}
	domain.NormalizeScene(&cp)
	return &cp
}

// normalizeSceneCopies 批量归一化场景 / 环节浅拷贝，不改存储对象。
func normalizeSceneCopies(items []*domain.Scene) []*domain.Scene {
	out := make([]*domain.Scene, 0, len(items))
	for _, sc := range items {
		if sc == nil {
			continue
		}
		out = append(out, normalizeSceneCopy(sc))
	}
	return out
}

// normalizeCriterionCopy 返回归一化后的验收标准浅拷贝（不改存储对象）。
func normalizeCriterionCopy(c *domain.Criterion) *domain.Criterion {
	if c == nil {
		return nil
	}
	cp := *c
	domain.NormalizeCriterion(&cp)
	return &cp
}

// normalizeCriterionCopies 批量归一化验收标准浅拷贝，不改存储对象。
func normalizeCriterionCopies(items []*domain.Criterion) []*domain.Criterion {
	out := make([]*domain.Criterion, 0, len(items))
	for _, c := range items {
		if c == nil {
			continue
		}
		out = append(out, normalizeCriterionCopy(c))
	}
	return out
}

func sortedLessons(items []*domain.Lesson, blueprints []*domain.Blueprint) []*domain.Lesson {
	pos := map[string]int{}
	for _, bp := range blueprints {
		for id, p := range blueprintOrder(bp) {
			pos[id] = p
		}
	}
	out := items
	if out == nil {
		out = []*domain.Lesson{}
	}
	sort.SliceStable(out, func(i, j int) bool {
		a, b := out[i], out[j]
		if c := compareIDs(a.CourseID, b.CourseID); c != 0 {
			return c < 0
		}
		pa, oka := pos[a.ID]
		pb, okb := pos[b.ID]
		switch {
		case !oka && !okb:
			return compareIDs(a.ID, b.ID) < 0
		case !oka:
			return false
		case !okb:
			return true
		case pa != pb:
			return pa < pb
		default:
			return compareIDs(a.ID, b.ID) < 0
		}
	})
	return out
}

// blueprintOrder 把课程蓝图摊平成课时顺序：章序在前、章内序在后，序号从 1 连续累加。
// 蓝图只存课时 ID、不复制课时数据；同一课时重复出现时取先出现的位置。
func blueprintOrder(bp *domain.Blueprint) map[string]int {
	pos := map[string]int{}
	if bp == nil {
		return pos
	}
	n := 0
	for _, ch := range bp.Chapters {
		for _, id := range ch.Lessons {
			if id == "" {
				continue
			}
			if _, ok := pos[id]; ok {
				continue
			}
			n++
			pos[id] = n
		}
	}
	return pos
}

// sortedBySortOrder 按 sortOrder 升序返回列表（未设置 sortOrder 的排末尾）。
//
// 仅用于仍带 sortOrder 的场景列表（Scene）：顺序由写入方给定，读取方不该各写一遍排序。
// 课时顺序见 sortedLessons（按课程蓝图摊平）。
// nil 切片转成空数组，避免 JSON 出 null。
func sortedBySortOrder[T any](items []*T) []*T {
	out := items
	if out == nil {
		out = []*T{}
	}
	sort.SliceStable(out, func(i, j int) bool {
		return sortOrderOf(out[i]) < sortOrderOf(out[j])
	})
	return out
}

// sortOrderOf 通过 JSON 取 sortOrder（泛型无法直接取字段，与 store 层同一手法）。
// 缺失时返回最大整数，让未设置顺序的排在最后。
func sortOrderOf[T any](v *T) int {
	raw, err := json.Marshal(v)
	if err != nil {
		return int(^uint(0) >> 1)
	}
	var m map[string]any
	if json.Unmarshal(raw, &m) != nil {
		return int(^uint(0) >> 1)
	}
	if n, ok := m["sortOrder"].(float64); ok && n > 0 {
		return int(n)
	}
	return int(^uint(0) >> 1)
}

// cascadeStep 是级联删除中的一步：删一条 + 失败回滚时放回同一条。
type cascadeStep struct {
	del     func() bool
	restore func()
}

// runCascade 按顺序执行级联删除；任一步失败时把已删记录按原 ID 放回并返回 false，
// 保证删除只有一个结果：整棵子树删掉，或者一条都没删（整体回滚）。
func runCascade(steps []cascadeStep) bool {
	done := make([]int, 0, len(steps))
	for i, step := range steps {
		if !step.del() {
			for j := len(done) - 1; j >= 0; j-- {
				steps[done[j]].restore()
			}
			return false
		}
		done = append(done, i)
	}
	return true
}
