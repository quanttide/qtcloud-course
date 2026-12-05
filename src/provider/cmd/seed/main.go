// 种子命令：加载 vibe-coding 教程数据（quanttide-course/data/profile/vibe-coding）到对象存储。
//
// 用法（生产/FC）：QTCLOUD_COURSE_STORE=oss QTCLOUD_OSS_*=<配置> go run ./cmd/seed --dir <vibe-coding目录>
// 用法（本地验证）：go run ./cmd/seed --dir <vibe-coding目录>（默认 local——cwd 下生成 courses.json 等）
// 幂等：已存在 Course("vibe-coding") 时跳过。

package main

import (
	"encoding/json"
	"flag"
	"fmt"
	"log"
	"os"
	"path/filepath"
	"sort"
	"strings"

	"github.com/quanttide/qtcloud-course-provider/internal/domain"
	"github.com/quanttide/qtcloud-course-provider/internal/store"
)

// sceneJSON 是每节课的 scene 数据文件（01-install-zed.json 等）。
type sceneJSON struct {
	Title       string `json:"title"`
	Description string `json:"description"`
	VideoURL    string `json:"videoUrl"`
	Steps       []struct {
		Order       int    `json:"order"`
		Title       string `json:"title"`
		Description string `json:"description"`
	} `json:"steps"`
}

// lessonIndex 是每阶段目录的 index.json。
type lessonIndex struct {
	Description string `json:"description"`
}

func main() {
	dir := flag.String("dir", "", "vibe-coding 数据目录")
	profileDir := flag.String("profile", "", "data/profile 目录（图文课时，读各课时 index.json）")
	flag.Parse()
	if *profileDir != "" {
		seedProfile(*profileDir)
		return
	}
	if *dir == "" {
		log.Fatal("用法: go run ./cmd/seed --dir <vibe-coding目录>（QTCLOUD_COURSE_STORE=oss 时写入 OSS）")
	}

	backend := newBackend()
	courses, _ := store.NewOSSCourseStore(backend)
	lessons, _ := store.NewOSSLessonStore(backend)
	scenes, _ := store.NewOSSSceneStore(backend)

	// 幂等：已 seed 过则跳过
	if _, ok := courses.Get("vibe-coding"); ok {
		log.Println("已存在 vibe-coding 数据，跳过")
		return
	}

	course := courses.Create(&domain.Course{Name: "氛围编程教程", Description: "Vibe Coding 系列教程", Status: "published"})
	if course == nil {
		log.Fatal("写入失败：对象存储不可达？请检查 QTCLOUD_OSS_* 配置")
	}
	// 固定课程 ID：与公开课程目录（seed-catalog）的 vibe-coding 课程一致
	courses.SetID(course, "vibe-coding")

	entries, err := os.ReadDir(*dir)
	if err != nil {
		log.Fatalf("read dir: %v", err)
	}
	dirs := []string{}
	for _, e := range entries {
		if e.IsDir() {
			dirs = append(dirs, e.Name())
		}
	}
	sort.Strings(dirs)

	for i, d := range dirs {
		lessonDir := filepath.Join(*dir, d)
		idx := readIndex(lessonDir)
		lesson := lessons.Create(&domain.Lesson{
			CourseID:    course.ID,
			Title:       d,
			Description: idx.Description,
			SortOrder:   i,
			Status:      "published",
		})

		sceneFiles := []string{}
		fs, _ := os.ReadDir(lessonDir)
		for _, f := range fs {
			if !f.IsDir() && strings.HasSuffix(f.Name(), ".json") && f.Name() != "index.json" {
				sceneFiles = append(sceneFiles, f.Name())
			}
		}
		sort.Strings(sceneFiles)

		var startSceneID string
		for _, sf := range sceneFiles {
			sj := readScene(filepath.Join(lessonDir, sf))
			// 当前上线范围只发布已录制视频课时；E1 排错 JSON 暂不进入播放器。
			if sj.VideoURL == "" {
				continue
			}
			scene := scenes.Create(&domain.Scene{
				LessonID:  lesson.ID,
				Title:     sj.Title,
				Slug:      strings.TrimSuffix(sf, ".json"),
				VideoURL:  sj.VideoURL,
				Steps:     toSteps(sj),
				VerifyTip: sj.Description,
				Choices:   []domain.Choice{},
			})
			if startSceneID == "" {
				startSceneID = scene.ID
			}
		}
		if startSceneID != "" {
			lesson.StartSceneID = startSceneID
			lessons.Update(lesson)
		}
	}

	fmt.Printf("seed 完成: course=%s lessons=%d\n", course.ID, len(dirs))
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

func readIndex(dir string) lessonIndex {
	raw, err := os.ReadFile(filepath.Join(dir, "index.json"))
	if err != nil {
		return lessonIndex{}
	}
	var idx lessonIndex
	_ = json.Unmarshal(raw, &idx)
	return idx
}

func readScene(path string) sceneJSON {
	raw, err := os.ReadFile(path)
	if err != nil {
		log.Fatalf("read scene %s: %v", path, err)
	}
	var sj sceneJSON
	if err := json.Unmarshal(raw, &sj); err != nil {
		log.Fatalf("parse scene %s: %v", path, err)
	}
	return sj
}

func toSteps(sj sceneJSON) []domain.Step {	steps := []domain.Step{}
	for i, st := range sj.Steps {
		content := st.Description
		if st.Title != "" {
			content = st.Title + "：" + st.Description
		}
		steps = append(steps, domain.Step{Order: i + 1, Content: content})
	}
	return steps
}

// ── data/profile 图文课时种子 ──

// profileLessonIndex 是 data/profile 下每个课时的 index.json（课时正文事实源）。
type profileLessonIndex struct {
	Title       string `json:"title"`
	Description string `json:"description"`
	Scenes      []struct {
		Title       string `json:"title"`
		Description string `json:"description"`
		Exception   *struct {
			Title       string `json:"title"`
			Description string `json:"description"`
		} `json:"exception"`
	} `json:"scenes"`
	Acceptance struct {
		Criteria []string `json:"criteria"`
		Method   string   `json:"method"`
		OnFail   string   `json:"on_fail"`
	} `json:"acceptance"`
}

// seedProfile 把 data/profile 下每个课程目录（topic）灌成 Course → Lesson → Scene + Criterion。
// 与 --dir 的差别：这里读图文课时（index.json 带 scenes/acceptance），视频场景走 --dir。
// 幂等：按课程名跳过已存在的课程（重灌用新桶或先删旧数据）。
func seedProfile(root string) {
	backend := newBackend()
	courses, _ := store.NewOSSCourseStore(backend)
	lessons, _ := store.NewOSSLessonStore(backend)
	scenes, _ := store.NewOSSSceneStore(backend)
	criteria, _ := store.NewOSSCriterionStore(backend)

	entries, err := os.ReadDir(root)
	if err != nil {
		log.Fatalf("read profile dir: %v", err)
	}
	topics := []string{}
	for _, e := range entries {
		if e.IsDir() {
			topics = append(topics, e.Name())
		}
	}
	sort.Strings(topics)

	var nCourse, nLesson, nScene, nCri int
	for ci, topic := range topics {
		topicDir := filepath.Join(root, topic)
		name := courseName(filepath.Join(topicDir, "README.md"), topic)
		if courses.NameExists(name, func(c *domain.Course) string { return c.Name }) {
			log.Printf("课程 %q 已存在，跳过", name)
			continue
		}
		course := courses.Create(&domain.Course{Name: name, Status: "published", SortOrder: ci + 1})
		if course == nil {
			log.Fatalf("写入课程失败：对象存储不可达？请检查 QTCLOUD_OSS_* 配置")
		}
		courses.SetID(course, topic) // 固定 ID = 目录名，与课件路径、站内路由同一套
		nCourse++

		subs, err := os.ReadDir(topicDir)
		if err != nil {
			log.Fatalf("read topic %s: %v", topic, err)
		}
		dirs := []string{}
		for _, s := range subs {
			if s.IsDir() {
				dirs = append(dirs, s.Name())
			}
		}
		sort.Strings(dirs)

		li := 0
		for _, d := range dirs {
			lessonDir := filepath.Join(topicDir, d)
			raw, err := os.ReadFile(filepath.Join(lessonDir, "index.json"))
			if err != nil {
				continue // 不是课时目录
			}
			var idx profileLessonIndex
			if err := json.Unmarshal(raw, &idx); err != nil {
				log.Fatalf("parse %s/index.json: %v", lessonDir, err)
			}
			lesson := lessons.Create(&domain.Lesson{
				CourseID:    course.ID,
				Title:       lessonTitle(idx.Title, d),
				Description: idx.Description,
				SortOrder:   li + 1,
				Status:      "published",
				Method:      idx.Acceptance.Method,
				OnFail:      idx.Acceptance.OnFail,
			})
			li++
			nLesson++

			var startSceneID string
			for si, s := range idx.Scenes {
				sc := scenes.Create(&domain.Scene{
					LessonID:  lesson.ID,
					Title:     s.Title,
					Slug:      fmt.Sprintf("%s-s%d", d, si+1),
					Body:      s.Description,
					SortOrder: si + 1,
					Steps:     []domain.Step{},
					Choices:   []domain.Choice{},
				})
				if s.Exception != nil {
					sc.Fallback = &domain.Fallback{Title: s.Exception.Title, Description: s.Exception.Description}
					scenes.Update(sc)
				}
				if startSceneID == "" {
					startSceneID = sc.ID
				}
				nScene++
			}
			if startSceneID != "" {
				lesson.StartSceneID = startSceneID
			}

			var ids []string
			for _, txt := range idx.Acceptance.Criteria {
				c := criteria.Create(&domain.Criterion{LessonID: lesson.ID, Title: txt, Description: txt})
				ids = append(ids, c.ID)
				nCri++
			}
			lesson.Criteria = ids
			lessons.Update(lesson)
		}
	}
	fmt.Printf("seed 完成: courses=%d lessons=%d scenes=%d criteria=%d\n", nCourse, nLesson, nScene, nCri)
}

// courseName 取课程中文名：topic/README.md 的一级标题，取不到时退回目录名。
func courseName(readmePath, fallback string) string {
	raw, err := os.ReadFile(readmePath)
	if err != nil {
		return fallback
	}
	for _, line := range strings.Split(string(raw), "\n") {
		line = strings.TrimSpace(line)
		if strings.HasPrefix(line, "# ") {
			name := strings.TrimSpace(strings.TrimPrefix(line, "# "))
			if name != "" {
				return name
			}
		}
	}
	return fallback
}

// lessonTitle 从 index.json 的 title 里剥出课时名：
// 事实源写法是「课程名 — 课时N：课时名」，前两段是课程与序号，课时名才是 Lesson.title。
func lessonTitle(raw, fallback string) string {
	title := strings.TrimSpace(raw)
	if title == "" {
		return fallback
	}
	if i := strings.LastIndex(title, "—"); i >= 0 {
		title = title[i+len("—"):]
	}
	if i := strings.LastIndex(title, "："); i >= 0 {
		title = title[i+len("："):]
	}
	title = strings.TrimSpace(title)
	if title == "" {
		return fallback
	}
	return title
}
