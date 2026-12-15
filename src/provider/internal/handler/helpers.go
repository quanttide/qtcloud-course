package handler

import (
	"encoding/json"
	"net/http"
	"sort"
	"strconv"
	"strings"
)

// writeJSON 写入 JSON 响应。
func writeJSON(w http.ResponseWriter, status int, v any) {
	w.Header().Set("Content-Type", "application/json")
	w.WriteHeader(status)
	json.NewEncoder(w).Encode(v)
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

// sortedBySortOrder 按 sortOrder 升序返回列表（未设置 sortOrder 的排末尾）。
//
// 仅用于仍带 sortOrder 的场景列表（Scene）：顺序由写入方给定，读取方不该各写一遍排序。
// 课程与课时已不带 sortOrder，顺序见 sortedByID。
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
