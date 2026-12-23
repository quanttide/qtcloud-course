package main

import "testing"

func TestMapLevel(t *testing.T) {
	keys := map[string]bool{"大一": true, "大二": true, "大三": true, "大四": true, "研一": true, "研二": true}
	isKey := func(k string) bool { return keys[k] }
	cases := []struct {
		in     string
		want   string
		wantOK bool
	}{
		{"通识", "大一", true},
		{"学科", "大二", true},
		{"领域", "大三", true},
		{"职业", "大四", true},
		{"研一", "研一", true},
		{"", "", true},
		{"高阶", "高阶", false},
	}
	for _, tc := range cases {
		got, ok := mapLevel(tc.in, isKey)
		if got != tc.want || ok != tc.wantOK {
			t.Errorf("mapLevel(%q) = (%q, %v), want (%q, %v)", tc.in, got, ok, tc.want, tc.wantOK)
		}
	}
}
