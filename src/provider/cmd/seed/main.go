// 种子命令：把课件事实源（data/profile 仓 + 数据桶里的视频课时源）装进 provider 的存储。
//
// 数据不进镜像、也不进仓：镜像只跑服务，内容由本命令写入对象存储（生产 QTCLOUD_COURSE_STORE=oss），
// 服务启动时从存储读出。视频课时源在数据桶 `source/vibe-coding/`，本命令落地后再读。
//
// 用法（生产）：QTCLOUD_COURSE_STORE=oss QTCLOUD_OSS_*=<配置> go run ./cmd/seed --profile <profile仓>
// 用法（本地）：go run ./cmd/seed --profile <profile仓>（默认 local——cwd 下生成 {table}.json）
// 覆盖：默认跳过已存在的课时；--overwrite 删旧后重建（内容改了要带这个）。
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

// sceneJSON 是视频课时的 scene 数据文件（01-install-zed.json 等）。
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

// lessonIndex 是视频课时目录的 index.json。
type lessonIndex struct {
	Description string `json:"description"`
}

// profileLessonIndex 是 data/profile 下每个图文课时的 index.json（课时正文事实源）。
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

func main() {
	profileDir := flag.String("profile", "", "data/profile 目录（图文课件事实源）")
	videoDir := flag.String("dir", "", "视频课时数据源：本地路径或 oss://桶/前缀；留空且 store=oss 时用桶里 source/vibe-coding/")
	overwrite := flag.Bool("overwrite", false, "删旧重建（内容变更时使用）；默认跳过已存在的课时")
	flag.Parse()

	videoSrc := *videoDir
	if videoSrc == "" && os.Getenv("QTCLOUD_COURSE_STORE") == "oss" {
		videoSrc = "oss://" + os.Getenv("QTCLOUD_OSS_BUCKET") + "/source/vibe-coding/"
	}
	if *profileDir == "" && videoSrc == "" {
		log.Fatal("用法: go run ./cmd/seed --profile <data/profile 目录> [--dir <视频数据源>] [--overwrite]")
	}

	backend := newBackend()
	courses, _ := store.NewOSSCourseStore(backend)
	lessons, _ := store.NewOSSLessonStore(backend)
	scenes, _ := store.NewOSSSceneStore(backend)
	criteria, _ := store.NewOSSCriterionStore(backend)

	var courseN, lessonN, sceneN, criN int
	if *profileDir != "" {
		c, l, s, k := seedProfile(*profileDir, *overwrite, courses, lessons, scenes, criteria)
		courseN, lessonN, sceneN, criN = courseN+c, lessonN+l, sceneN+s, criN+k
	}
	if videoSrc != "" {
		videoDir, cleanup, err := materialize(videoSrc)
		if err != nil {
			log.Fatalf("视频课时源 %s 落地失败: %v", videoSrc, err)
		}
		defer cleanup()
		l, s := seedVideo(videoDir, *overwrite, courses, lessons, scenes, criteria)
		lessonN, sceneN = lessonN+l, sceneN+s
	}
	fmt.Printf("seed 完成: courses=%d lessons=%d scenes=%d criteria=%d\n", courseN, lessonN, sceneN, criN)
}

// ensureCourse 按课程 ID（topic 目录名）复用课程，不存在才创建。
// 课程是容器，已有记录时只挂课时、不改名——名字归 profile 仓的 README，由人维护。
func ensureCourse(courses *store.OSSStore[domain.Course], topic, name, desc string, sortOrder int) *domain.Course {
	if c, ok := courses.Get(topic); ok {
		return c
	}
	created := courses.Create(&domain.Course{
		Name:        name,
		Description: desc,
		Status:      "published",
		SortOrder:   sortOrder,
	})
	if created == nil {
		log.Fatalf("写入课程失败：存储不可达？请检查 QTCLOUD_OSS_* 配置")
	}
	courses.SetID(created, topic)
	return created
}

// upsertLesson 以固定 ID 建课时：已存在时按 overwrite 决定跳过或删旧重建（连带场景与标准）。
// 固定 ID 是 lite 定位课时的依据（<topic>-<课时目录>），不能随重灌变化。
func upsertLesson(lessons *store.OSSStore[domain.Lesson], scenes *store.OSSStore[domain.Scene], criteria *store.OSSStore[domain.Criterion],
	l *domain.Lesson, id string, overwrite bool) *domain.Lesson {
	if _, ok := lessons.Get(id); ok {
		if !overwrite {
			return nil
		}
		for _, sc := range scenes.ListWhere("lessonId", id) {
			scenes.Delete(sc.ID)
		}
		for _, cr := range criteria.ListWhere("lessonId", id) {
			criteria.Delete(cr.ID)
		}
		lessons.Delete(id)
	}
	created := lessons.Create(l)
	lessons.SetID(created, id)
	return created
}

// seedProfile 把 data/profile 的每个课程目录灌成 Course → Lesson → Scene + Criterion。
// 只吃带 index.json 的课时目录（图文课件）；视频课时走 seedVideo。
func seedProfile(root string, overwrite bool,
	courses *store.OSSStore[domain.Course], lessons *store.OSSStore[domain.Lesson],
	scenes *store.OSSStore[domain.Scene], criteria *store.OSSStore[domain.Criterion]) (int, int, int, int) {

	entries, err := os.ReadDir(root)
	if err != nil {
		log.Fatalf("read profile dir: %v", err)
	}
	topics := []string{}
	for _, e := range entries {
		// 跳过 .git 之类：profile 是 git 子模块，工作区里混着版本控制目录
		if e.IsDir() && !strings.HasPrefix(e.Name(), ".") {
			topics = append(topics, e.Name())
		}
	}
	sort.Strings(topics)

	var courseN, lessonN, sceneN, criN int
	for ci, topic := range topics {
		topicDir := filepath.Join(root, topic)
		name := courseName(filepath.Join(topicDir, "README.md"), topic)
		if _, existed := courses.Get(topic); !existed {
			courseN++
		}
		course := ensureCourse(courses, topic, name, "", ci+1)
		_ = course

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
				continue // 不是图文课时目录
			}
			var idx profileLessonIndex
			if err := json.Unmarshal(raw, &idx); err != nil {
				log.Fatalf("parse %s/index.json: %v", lessonDir, err)
			}
			li++
			lessonID := topic + "-" + d
			lesson := upsertLesson(lessons, scenes, criteria, &domain.Lesson{
				CourseID:    topic,
				Title:       lessonTitle(idx.Title, d),
				Description: idx.Description,
				SortOrder:   li,
				Status:      "published",
				Method:      idx.Acceptance.Method,
				OnFail:      idx.Acceptance.OnFail,
			}, lessonID, overwrite)
			if lesson == nil {
				log.Printf("课时 %s 已存在，跳过（--overwrite 可重建）", lessonID)
				continue
			}
			lessonN++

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
				sceneN++
			}
			if startSceneID != "" {
				lesson.StartSceneID = startSceneID
			}

			var ids []string
			for _, txt := range idx.Acceptance.Criteria {
				c := criteria.Create(&domain.Criterion{LessonID: lesson.ID, Title: txt, Description: txt})
				ids = append(ids, c.ID)
				criN++
			}
			lesson.Criteria = ids
			lessons.Update(lesson)
		}
	}
	return courseN, lessonN, sceneN, criN
}

// seedVideo 装载视频课时（数据桶 source/vibe-coding 落地后的目录）：每课时一目录，场景 json 带 videoUrl + steps。
// 课程本身归 profile 仓的 README，由 seedProfile 建——这里不建、不改名，仓里与代码里都不留课程数据。
func seedVideo(dir string, overwrite bool,
	courses *store.OSSStore[domain.Course], lessons *store.OSSStore[domain.Lesson],
	scenes *store.OSSStore[domain.Scene], criteria *store.OSSStore[domain.Criterion]) (int, int) {

	topic := filepath.Base(filepath.Clean(dir)) // vibe-coding
	course, ok := courses.Get(topic)
	if !ok {
		log.Fatalf("课程 %s 不存在：先用 --profile 从 profile 仓建课，再装视频课时", topic)
	}

	entries, err := os.ReadDir(dir)
	if err != nil {
		log.Fatalf("read video dir: %v", err)
	}
	dirs := []string{}
	for _, e := range entries {
		if e.IsDir() {
			dirs = append(dirs, e.Name())
		}
	}
	sort.Strings(dirs)

	var lessonN, sceneN int
	for i, d := range dirs {
		lessonDir := filepath.Join(dir, d)
		idx := readIndex(lessonDir)
		lessonID := topic + "-" + d
		lesson := upsertLesson(lessons, scenes, criteria, &domain.Lesson{
			CourseID:    course.ID,
			Title:       d,
			Description: idx.Description,
			SortOrder:   i + 1,
			Status:      "published",
		}, lessonID, overwrite)
		if lesson == nil {
			log.Printf("课时 %s 已存在，跳过（--overwrite 可重建）", lessonID)
			continue
		}
		lessonN++

		sceneFiles := []string{}
		fs, _ := os.ReadDir(lessonDir)
		for _, f := range fs {
			if !f.IsDir() && strings.HasSuffix(f.Name(), ".json") && f.Name() != "index.json" {
				sceneFiles = append(sceneFiles, f.Name())
			}
		}
		sort.Strings(sceneFiles)

		var startSceneID string
		si := 0
		for _, sf := range sceneFiles {
			sj := readScene(filepath.Join(lessonDir, sf))
			// 只发布已录制视频的场景；E1 排错 JSON 暂不进播放器。
			if sj.VideoURL == "" {
				continue
			}
			si++
			scene := scenes.Create(&domain.Scene{
				LessonID:  lesson.ID,
				Title:     sj.Title,
				Slug:      strings.TrimSuffix(sf, ".json"),
				VideoURL:  sj.VideoURL,
				Steps:     toSteps(sj),
				VerifyTip: sj.Description,
				SortOrder: si,
				Choices:   []domain.Choice{},
			})
			if startSceneID == "" {
				startSceneID = scene.ID
			}
			sceneN++
		}
		if startSceneID != "" {
			lesson.StartSceneID = startSceneID
			lessons.Update(lesson)
		}
	}
	return lessonN, sceneN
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

// materialize 把数据源落到本地目录：本地路径原样返回；oss://桶/前缀 先下载到临时目录。
// 目录取前缀最后一段（seedVideo 拿它当课程 ID），用完由 cleanup 删掉。
func materialize(src string) (string, func(), error) {
	if !strings.HasPrefix(src, "oss://") {
		return src, func() {}, nil
	}
	u := strings.TrimPrefix(src, "oss://")
	slash := strings.Index(u, "/")
	if slash < 0 {
		return "", nil, fmt.Errorf("oss 源要写成 oss://桶/前缀，拿到 %q", src)
	}
	bucketName, prefix := u[:slash], strings.Trim(u[slash:], "/")+"/"

	ossStore, err := store.NewOSS(store.OSSConfig{
		Endpoint:        os.Getenv("QTCLOUD_OSS_ENDPOINT"),
		Bucket:          bucketName,
		AccessKeyID:     os.Getenv("QTCLOUD_OSS_ACCESS_KEY_ID"),
		AccessKeySecret: os.Getenv("QTCLOUD_OSS_ACCESS_KEY_SECRET"),
	})
	if err != nil {
		return "", nil, err
	}
	tmp, err := os.MkdirTemp("", "course-seed-")
	if err != nil {
		return "", nil, err
	}
	cleanup := func() { _ = os.RemoveAll(tmp) }
	dst := filepath.Join(tmp, filepath.Base(filepath.Clean(prefix)))
	n, err := ossStore.DownloadPrefix(prefix, dst)
	if err != nil {
		cleanup()
		return "", nil, err
	}
	if n == 0 {
		cleanup()
		return "", nil, fmt.Errorf("%s 下没有对象", prefix)
	}
	log.Printf("视频课时源 %s → %s（%d 个文件）", prefix, dst, n)
	return dst, cleanup, nil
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

func toSteps(sj sceneJSON) []domain.Step {
	steps := []domain.Step{}
	for i, st := range sj.Steps {
		content := st.Description
		if st.Title != "" {
			content = st.Title + "：" + st.Description
		}
		steps = append(steps, domain.Step{Order: i + 1, Content: content})
	}
	return steps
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
