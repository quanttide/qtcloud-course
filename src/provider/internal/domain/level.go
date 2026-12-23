package domain

// Level 是学年字典项：课程层级的取值与顺序由后台维护（初装 大一 → 研二），
// Course.Level 存字典项 Key。Key 唯一且不可改；ID 与 Key 同值。
type Level struct {
	ID        string `json:"id"`
	Key       string `json:"key"`
	Label     string `json:"label,omitempty"`
	SortOrder int    `json:"sortOrder"`
	// Enabled 为 false 表示停用；缺省视为启用（写入时归一化为 true）。
	Enabled *bool `json:"enabled,omitempty"`
}

// EnabledValue 报告字典项是否启用：enabled 缺省视为启用。
func (l *Level) EnabledValue() bool {
	return l.Enabled == nil || *l.Enabled
}

// DefaultLevelKeys 是学年字典的初装项（顺序即 sortOrder）。
var DefaultLevelKeys = []string{"大一", "大二", "大三", "大四", "研一", "研二"}

// DefaultLevels 返回初装的学年字典项（ID 由存储层按 Key 落）。
func DefaultLevels() []Level {
	out := make([]Level, 0, len(DefaultLevelKeys))
	for i, key := range DefaultLevelKeys {
		on := true
		out = append(out, Level{Key: key, SortOrder: i + 1, Enabled: &on})
	}
	return out
}
