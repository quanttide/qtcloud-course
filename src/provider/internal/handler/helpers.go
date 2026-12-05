package handler

import (
	"encoding/json"
	"net/http"
	"sort"
)

// writeJSON 写入 JSON 响应。
func writeJSON(w http.ResponseWriter, status int, v any) {
	w.Header().Set("Content-Type", "application/json")
	w.WriteHeader(status)
	json.NewEncoder(w).Encode(v)
}

// sortedBySortOrder 按 sortOrder 升序返回列表（未设置 sortOrder 的排末尾）。
//
// 顺序是内容的一部分：课时顺序、场景顺序由写入方给定，读取方不该各写一遍排序。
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
