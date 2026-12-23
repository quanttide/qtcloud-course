// 迁移命令：把存量课程的段位 level 映射为学年 key，并清掉已下线的 difficulty 字段。
//
// 映射：通识→大一、学科→大二、领域→大三、职业→大四；已是学年字典 key 或空值保持不变，
// 未知值原样保留并列出。默认 dry-run 只打印计划；带 -apply 才写回。
//
// 用法（生产）：QTCLOUD_COURSE_STORE=oss QTCLOUD_OSS_*=<配置> go run ./cmd/migrate-levels [-apply]
// 用法（本地）：go run ./cmd/migrate-levels [-apply]（默认 local）
package main

import (
	"context"
	"encoding/json"
	"flag"
	"fmt"
	"log"
	"os"
	"sort"

	"github.com/quanttide/qtcloud-course-provider/internal/store"
)

// trackToLevel 是存量段位到学年的映射（0.3.0 一次性迁移）。
var trackToLevel = map[string]string{
	"通识": "大一",
	"学科": "大二",
	"领域": "大三",
	"职业": "大四",
}

// mapLevel 计算迁移后的 level：已是字典 key 或空值保持不变；段位按映射表；
// 未知值返回 ok=false（保持原值）。
func mapLevel(level string, isKey func(string) bool) (string, bool) {
	if level == "" || isKey(level) {
		return level, true
	}
	if mapped, ok := trackToLevel[level]; ok {
		return mapped, true
	}
	return level, false
}

func main() {
	apply := flag.Bool("apply", false, "写回迁移结果（默认 dry-run 只打印计划）")
	flag.Parse()

	backend := newBackend()
	courses, _ := store.NewOSSCourseStore(backend)
	levels, _ := store.NewOSSLevelStore(backend) // 空表时初装默认六项

	isKey := func(k string) bool {
		_, ok := levels.Get(k)
		return ok
	}
	// 存量 difficulty 从原始快照读出（模型已删字段，按 JSON 判断）。
	withDifficulty := rawDifficultyCourses(backend)

	rows := courses.List()
	sort.SliceStable(rows, func(i, j int) bool { return rows[i].ID < rows[j].ID })

	changed, unknown := 0, 0
	for _, c := range rows {
		newLevel, ok := mapLevel(c.Level, isKey)
		if !ok {
			unknown++
			fmt.Printf("UNKNOWN\t%s\t%s\tlevel=%q 保留原值\n", c.ID, c.Title, c.Level)
			continue
		}
		action := "level 不变"
		if newLevel != c.Level {
			action = fmt.Sprintf("level %s -> %s", c.Level, newLevel)
		}
		diff := ""
		if withDifficulty[c.ID] != "" {
			diff = "；清 difficulty=" + withDifficulty[c.ID]
		}
		needsChange := newLevel != c.Level || withDifficulty[c.ID] != ""
		if needsChange {
			changed++
		}
		fmt.Printf("PLAN\t%s\t%s\t%s%s\n", c.ID, c.Title, action, diff)
		if !*apply || !needsChange {
			continue
		}
		c.Level = newLevel
		if _, ok := courses.Update(c); !ok {
			log.Fatalf("写回 %s 失败", c.ID)
		}
	}
	mode := "dry-run"
	if *apply {
		mode = "apply"
	}
	fmt.Printf("完成（%s）：课程 %d 门，待变 %d 门，未知 level %d 门\n", mode, len(rows), changed, unknown)
	if !*apply && changed > 0 {
		fmt.Println("加 -apply 写回")
	}
}

// rawDifficultyCourses 读原始 courses 快照，返回 课程ID → difficulty（仅非空）。
// 模型已删除 Difficulty 字段，这里直接从 JSON 判断存量值（dry-run 可核对清掉了什么）。
func rawDifficultyCourses(backend store.Store) map[string]string {
	out := map[string]string{}
	raw, err := backend.Get(context.Background(), "courses.json")
	if err != nil {
		return out
	}
	var items []map[string]any
	if json.Unmarshal(raw, &items) != nil {
		return out
	}
	for _, item := range items {
		id, _ := item["id"].(string)
		if d, ok := item["difficulty"].(string); ok && d != "" {
			out[id] = d
		}
	}
	return out
}

// newBackend 选择存储后端：QTCLOUD_COURSE_STORE=oss → 阿里云 OSS（生产 FC）；
// 否则本地文件（默认，cwd 下 key 即文件路径，本地开发/验证）。
func newBackend() store.Store {
	if os.Getenv("QTCLOUD_COURSE_STORE") == "oss" {
		ossStore, err := store.NewOSS(store.OSSConfig{
			Endpoint:        os.Getenv("QTCLOUD_OSS_ENDPOINT"),
			Bucket:          os.Getenv("QTCLOUD_OSS_BUCKET"),
			AccessKeyID:     os.Getenv("QTCLOUD_OSS_ACCESS_KEY_ID"),
			AccessKeySecret: os.Getenv("QTCLOUD_OSS_ACCESS_KEY_SECRET"),
		})
		if err != nil {
			log.Fatalf("oss init: %v", err)
		}
		return ossStore
	}
	return store.NewLocal()
}
