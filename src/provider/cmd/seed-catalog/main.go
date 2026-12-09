// 种子命令：课程目录（阶梯顺序与暂未开放课程的占位课时）+ 生产实习内容。
//
// 目录是业务数据，不在代码里：读数据桶 source/catalog/courses.json 与
// source/catalog/prod-internship.json。本地验证用 local 后端时，把这两个对象取到
// cwd 下的同名路径即可（local 后端的 key 就是文件路径）。
//
// 用法（生产/FC）：QTCLOUD_COURSE_STORE=oss QTCLOUD_OSS_*=<配置> go run ./cmd/seed-catalog
// 用法（本地验证）：go run ./cmd/seed-catalog（默认 local）
// 幂等：已存在 Course("prod") 时跳过。SortOrder 按 courses.json 里的顺序。

package main

import (
	"context"
	"encoding/json"
	"fmt"
	"log"
	"os"

	"github.com/quanttide/qtcloud-course-provider/internal/domain"
	"github.com/quanttide/qtcloud-course-provider/internal/store"
)

// 目录事实源（相对数据桶根；local 后端即 cwd 下的同名路径）。
const (
	catalogKey = "source/catalog/courses.json"
	prodKey    = "source/catalog/prod-internship.json"
)

// courseSpec 是 courses.json 里的一门课；Lessons 是暂未开放课程的占位课时。
type courseSpec struct {
	ID          string   `json:"id"`
	Name        string   `json:"name"`
	Description string   `json:"description"`
	Status      string   `json:"status"`
	Lessons     []string `json:"lessons"`
}

type catalogJSON struct {
	Courses []courseSpec `json:"courses"`
}

// courseJSON 是生产实习数据结构（source/catalog/prod-internship.json）。
type courseJSON struct {
	Name    string `json:"name"`
	Modules []struct {
		Name    string `json:"name"`
		Lessons []struct {
			Title    string `json:"title"`
			Duration int    `json:"duration"`
			Type     string `json:"type"`
			Content  string `json:"content"`
		} `json:"lessons"`
	} `json:"modules"`
}

func main() {
	backend := newBackend()
	courses, _ := store.NewOSSCourseStore(backend)
	lessons, _ := store.NewOSSLessonStore(backend)
	scenes, _ := store.NewOSSSceneStore(backend)

	// 幂等：已存在则跳过
	if _, ok := courses.Get("prod"); ok {
		log.Println("课程目录已存在，跳过")
		return
	}

	catalog := loadCatalog(backend)
	prod := loadProd(backend)
	log.Printf("生产实习数据：%d 模块", len(prod.Modules))

	for i, spec := range catalog.Courses {
		course := courses.Create(&domain.Course{
			Name:        spec.Name,
			Description: spec.Description,
			Status:      spec.Status,
			SortOrder:   i + 1,
		})
		if course == nil {
			log.Fatal("写入失败：对象存储不可达？请检查 QTCLOUD_OSS_* 配置")
		}
		// id 固定（前端契约：生产实习 id=prod；其余按 slug）
		courses.SetID(course, spec.ID)
		course.ID = spec.ID

		switch {
		case spec.ID == "prod":
			seedProd(lessons, scenes, course, prod)
		case spec.ID == "vibe-coding":
			// 氛围编程的真实场景（含视频）由 cmd/seed 提供，此处不建占位课时，避免覆盖
		default:
			seedLocked(lessons, scenes, course, spec)
		}
	}
	log.Printf("seeded %d courses", len(catalog.Courses))
}

// loadCatalog 读目录事实源；取不到就停——没有代码里的副本可退。
func loadCatalog(backend store.Store) catalogJSON {
	raw, err := backend.Get(context.Background(), catalogKey)
	if err != nil {
		log.Fatalf("读 %s 失败: %v（先把数据桶里的 source/catalog/ 取到本地同名路径）", catalogKey, err)
	}
	var catalog catalogJSON
	if err := json.Unmarshal(raw, &catalog); err != nil {
		log.Fatalf("parse %s: %v", catalogKey, err)
	}
	if len(catalog.Courses) == 0 {
		log.Fatalf("%s 里没有课程", catalogKey)
	}
	return catalog
}

// loadProd 读生产实习内容。
func loadProd(backend store.Store) courseJSON {
	raw, err := backend.Get(context.Background(), prodKey)
	if err != nil {
		log.Fatalf("读 %s 失败: %v（先把数据桶里的 source/catalog/ 取到本地同名路径）", prodKey, err)
	}
	var prod courseJSON
	if err := json.Unmarshal(raw, &prod); err != nil {
		log.Fatalf("parse %s: %v", prodKey, err)
	}
	return prod
}

// seedProd 生产实习：模块展平为课时（跨模块按 SortOrder 全序），正文存 Scene.VerifyTip。
func seedProd(lessons *store.OSSStore[domain.Lesson], scenes *store.OSSStore[domain.Scene], course *domain.Course, prod courseJSON) {
	sortOrder := 0
	for _, m := range prod.Modules {
		for _, l := range m.Lessons {
			sortOrder++
			lesson := lessons.Create(&domain.Lesson{
				CourseID:    course.ID,
				Title:       l.Title,
				Description: l.Type + "课时",
				Duration:    l.Duration,
				SortOrder:   sortOrder,
				Status:      "published",
			})
			// 阅读/练习型课时：1 个正文场景（无视频）
			scene := scenes.Create(&domain.Scene{
				LessonID:  lesson.ID,
				Title:     l.Title,
				Slug:      "intro",
				VerifyTip: l.Content,
			})
			lesson.StartSceneID = scene.ID
			lessons.Update(lesson)
		}
	}
}

// seedLocked 暂未开放课程：课时占位。
func seedLocked(lessons *store.OSSStore[domain.Lesson], scenes *store.OSSStore[domain.Scene], course *domain.Course, spec courseSpec) {
	for i, title := range spec.Lessons {
		lesson := lessons.Create(&domain.Lesson{
			CourseID:  course.ID,
			Title:     title,
			SortOrder: i + 1,
			Duration:  10,
			Status:    "published",
		})
		scene := scenes.Create(&domain.Scene{LessonID: lesson.ID, Title: title, Slug: "intro", VerifyTip: "本课时为阅读型内容：" + title + "。"})
		lesson.StartSceneID = scene.ID
		lessons.Update(lesson)
	}
	fmt.Printf("locked 课程已建：%s\n", course.ID)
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
