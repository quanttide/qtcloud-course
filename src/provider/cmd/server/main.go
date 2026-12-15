package main

import (
	"fmt"
	course "github.com/quanttide/quanttide-course-toolkit/packages/go/pkg"
	"log"
	"net/http"

	"github.com/quanttide/qtcloud-course-provider/internal/config"
	"github.com/quanttide/qtcloud-course-provider/internal/handler"
	"github.com/quanttide/qtcloud-course-provider/internal/store"
	"github.com/quanttide/quanttide-auth-toolkit/packages/go/pkg/identity"
)

func main() {
	cfg := config.Load()
	mux, err := newRouter(cfg)
	if err != nil {
		log.Fatalf("router init: %v", err)
	}
	log.Printf("qtcloud-course-provider starting on %s (store=%s)", cfg.ListenAddr, cfg.Store)
	if err := http.ListenAndServe(cfg.ListenAddr, withCORS(mux)); err != nil {
		log.Fatalf("server error: %v", err)
	}
}

// withCORS 允许浏览器端跨域读内容 API。
//
// 站点（lite.course.cloud.quanttide.com）与服务（FC）不同源，前端直接 fetch 需要 CORS；
// 内容接口全是公开只读 + 少数写接口，这里放行任意来源，写接口的实际权限后续由令牌层决定。
func withCORS(next http.Handler) http.Handler {
	return http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		h := w.Header()
		h.Set("Access-Control-Allow-Origin", "*")
		h.Set("Access-Control-Allow-Methods", "GET, POST, PUT, DELETE, OPTIONS")
		h.Set("Access-Control-Allow-Headers", "Content-Type, Authorization, If-Match")
		if r.Method == http.MethodOptions {
			w.WriteHeader(http.StatusNoContent)
			return
		}
		next.ServeHTTP(w, r)
	})
}

// newRouter 创建并配置所有路由，可单独测试。
// 持久化：QTCLOUD_COURSE_STORE=oss 时启用对象存储（生产 FC 可读写、容器回收数据仍在），
// 否则内存（默认/测试）。
func newRouter(cfg *config.Config) (*http.ServeMux, error) {
	courseStore, lessonStore, sceneStore, criterionStore, err := newStores(cfg)
	if err != nil {
		return nil, err
	}

	ch := handler.NewCourseHandler(courseStore)      // 写操作
	crh := handler.NewCourseReadHandler(courseStore) // 读入口（内容实体）
	lh := handler.NewLessonHandler(lessonStore, courseStore)
	sh := handler.NewSceneHandler(sceneStore, lessonStore)
	crith := handler.NewCriterionHandler(criterionStore, lessonStore, sceneStore)
	auth := identity.New(cfg.AuthBase())
	mux := buildMux(auth, ch, crh, lh, sh, crith)
	return mux, nil
}

// newStores 按配置创建 4 个资源 store（course/lesson/scene/criterion）。
// 内存分支各建独立实例；OSS 分支共享同一后端，各表独立对象（{table}.json）。
func newStores(cfg *config.Config) (handler.CourseStorer, handler.LessonStorer, handler.SceneStorer, handler.CriterionStorer, error) {
	switch cfg.Store {
	case "oss":
		backend, err := store.NewOSS(store.OSSConfig{
			Endpoint:        cfg.OSSEndpoint,
			Bucket:          cfg.OSSBucket,
			AccessKeyID:     cfg.OSSAccessKeyID,
			AccessKeySecret: cfg.OSSAccessKeySecret,
		})
		if err != nil {
			return nil, nil, nil, nil, fmt.Errorf("oss init: %w", err)
		}
		cs, err := store.NewOSSCourseStore(backend)
		if err != nil {
			return nil, nil, nil, nil, err
		}
		ls, err := store.NewOSSLessonStore(backend)
		if err != nil {
			return nil, nil, nil, nil, err
		}
		ss, err := store.NewOSSSceneStore(backend)
		if err != nil {
			return nil, nil, nil, nil, err
		}
		cris, err := store.NewOSSCriterionStore(backend)
		if err != nil {
			return nil, nil, nil, nil, err
		}
		return cs, ls, ss, cris, nil
	case "local":
		// 本地文件后端：seed --local 写出的 {table}.json 由服务端直接读，用于本地端到端核对。
		backend := store.NewLocal()
		cs, err := store.NewOSSCourseStore(backend)
		if err != nil {
			return nil, nil, nil, nil, err
		}
		ls, err := store.NewOSSLessonStore(backend)
		if err != nil {
			return nil, nil, nil, nil, err
		}
		ss, err := store.NewOSSSceneStore(backend)
		if err != nil {
			return nil, nil, nil, nil, err
		}
		cris, err := store.NewOSSCriterionStore(backend)
		if err != nil {
			return nil, nil, nil, nil, err
		}
		return cs, ls, ss, cris, nil
	default: // memory（默认/测试）
		return store.NewCourseStore(), store.NewLessonStore(), store.NewSceneStore(), store.NewCriterionStore(), nil
	}
}

// buildMux 组装路由（内存/OSS 共用）。
// 单一路由面：一套资源接口承担内容编辑与学员交付；服务端只出内容实体，
// 展示层组装（目录卡片、播放器 segments 等）属应用侧职责（见 qtclass src/provider）。
// 课程树三级结构：Course → Lesson → Scene，Criterion 作为课时/场景的子资源管理。
func buildMux(auth *identity.Client, ch *handler.CourseHandler, crh *handler.CourseReadHandler, lh *handler.LessonHandler, sh *handler.SceneHandler, crith *handler.CriterionHandler) *http.ServeMux {
	mux := http.NewServeMux()
	// 读公开；写入面一律经 qtcloud-auth 核对 role=admin。
	admin := func(h http.HandlerFunc) http.HandlerFunc { return handler.RequireAdmin(auth, h) }

	// Course
	mux.HandleFunc(http.MethodGet+" "+course.RouteCourses, crh.List)
	mux.HandleFunc(http.MethodGet+" "+course.RouteCourse, crh.Get)
	mux.HandleFunc(http.MethodPost+" "+course.RouteCourses, admin(ch.Create))
	mux.HandleFunc(http.MethodPut+" "+course.RouteCourse, admin(ch.Update))
	mux.HandleFunc(http.MethodDelete+" "+course.RouteCourse, admin(ch.Delete))

	// Lesson（全局 + 课程子路由；按 ID 升序，建课时顺序即顺序）
	mux.HandleFunc(http.MethodGet+" "+course.RouteLessons, lh.List)
	mux.HandleFunc(http.MethodPost+" "+course.RouteLessons, admin(lh.Create))
	mux.HandleFunc(http.MethodGet+" "+course.RouteLesson, lh.Get)
	mux.HandleFunc(http.MethodPut+" "+course.RouteLesson, admin(lh.Update))
	mux.HandleFunc(http.MethodDelete+" "+course.RouteLesson, admin(lh.Delete))
	mux.HandleFunc(http.MethodGet+" "+course.RouteCourseLessons, lh.ListByCourse)
	mux.HandleFunc(http.MethodPost+" "+course.RouteCourseLessons, admin(lh.CreateByCourse))

	// Scene（嵌套路由：场景作为课时的子资源）
	mux.HandleFunc(http.MethodGet+" "+course.RouteScene, sh.Get)
	mux.HandleFunc(http.MethodPut+" "+course.RouteScene, admin(sh.Update))
	mux.HandleFunc(http.MethodDelete+" "+course.RouteScene, admin(sh.Delete))
	mux.HandleFunc(http.MethodGet+" "+course.RouteLessonScenes, sh.ListByLesson)
	mux.HandleFunc(http.MethodPost+" "+course.RouteLessonScenes, admin(sh.CreateByLesson))

	// Criterion（验收标准：课时级与场景级子路由 + 全局清单）
	mux.HandleFunc(http.MethodGet+" "+course.RouteCriteria, crith.ListAll)
	mux.HandleFunc(http.MethodGet+" "+course.RouteCriterion, crith.Get)
	mux.HandleFunc(http.MethodPut+" "+course.RouteCriterion, admin(crith.Update))
	mux.HandleFunc(http.MethodDelete+" "+course.RouteCriterion, admin(crith.Delete))
	mux.HandleFunc(http.MethodGet+" "+course.RouteLessonCriteria, crith.ListByLesson)
	mux.HandleFunc(http.MethodPost+" "+course.RouteLessonCriteria, admin(crith.CreateByLesson))
	mux.HandleFunc(http.MethodGet+" "+course.RouteSceneCriteria, crith.ListByScene)
	mux.HandleFunc(http.MethodPost+" "+course.RouteSceneCriteria, admin(crith.CreateByScene))

	// Health
	mux.HandleFunc("GET /healthz", func(w http.ResponseWriter, r *http.Request) {
		w.Header().Set("Content-Type", "application/json")
		w.Write([]byte(`{"status":"ok"}`))
	})

	return mux
}
