package main

import (
	"fmt"
	"log"
	"net/http"

	"github.com/quanttide/quanttide-auth-toolkit/packages/go/pkg/identity"

	"github.com/quanttide/qtcloud-course-provider/internal/compose"
	"github.com/quanttide/qtcloud-course-provider/internal/config"
	"github.com/quanttide/qtcloud-course-provider/internal/domain"
	"github.com/quanttide/qtcloud-course-provider/internal/handler"
	"github.com/quanttide/qtcloud-course-provider/internal/llm"
	"github.com/quanttide/qtcloud-course-provider/internal/store"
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

// storeSet 是服务依赖的 8 个资源 store：course/lesson/scene/criterion + blueprint/example/plan + 学年字典 levels。
type storeSet struct {
	courses    handler.CourseStorer
	lessons    handler.LessonStorer
	scenes     handler.SceneStorer
	criteria   handler.CriterionStorer
	blueprints handler.BlueprintStorer
	examples   handler.ExampleStorer
	plans      handler.PlanStorer
	levels     handler.LevelStorer
}

// newRouter 创建并配置所有路由，可单独测试。
// 持久化：QTCLOUD_COURSE_STORE=oss 时启用对象存储（生产 FC 可读写、容器回收数据仍在），
// 否则内存（默认/测试）。
func newRouter(cfg *config.Config) (*http.ServeMux, error) {
	st, err := newStores(cfg)
	if err != nil {
		return nil, err
	}

	ch := handler.NewCourseHandler(st.courses, st.lessons, st.scenes, st.criteria, st.levels) // 写操作（删除级联）
	crh := handler.NewCourseReadHandler(st.courses)                                           // 读入口（内容实体）
	lh := handler.NewLessonHandler(st.lessons, st.courses, st.scenes, st.criteria, st.blueprints)
	sh := handler.NewSceneHandler(st.scenes, st.lessons)
	crith := handler.NewCriterionHandler(st.criteria, st.lessons, st.scenes)
	bph := handler.NewBlueprintHandler(st.blueprints, st.courses, st.lessons)
	exh := handler.NewExampleHandler(st.examples, st.courses)
	comp := compose.New(llm.New(cfg.LLMBaseURL, cfg.LLMAPIKey, cfg.LLMModel))
	ph := handler.NewPlanHandler(st.plans, st.courses, st.lessons, st.blueprints, st.examples, comp)
	lvh := handler.NewLevelHandler(st.levels, st.courses)
	auth := identity.New(cfg.AuthBase())
	mux := buildMux(auth, ch, crh, lh, sh, crith, bph, exh, ph, lvh)
	return mux, nil
}

// newStores 按配置创建各资源 store。
// 内存分支各建独立实例；OSS 分支共享同一后端，各表独立对象（{table}.json）。
func newStores(cfg *config.Config) (*storeSet, error) {
	switch cfg.Store {
	case "oss":
		backend, err := store.NewOSS(store.OSSConfig{
			Endpoint:        cfg.OSSEndpoint,
			Bucket:          cfg.OSSBucket,
			AccessKeyID:     cfg.OSSAccessKeyID,
			AccessKeySecret: cfg.OSSAccessKeySecret,
		})
		if err != nil {
			return nil, fmt.Errorf("oss init: %w", err)
		}
		return newStoresFromBackend(backend)
	case "local":
		// 本地文件后端：seed --local 写出的 {table}.json 由服务端直接读，用于本地端到端核对。
		return newStoresFromBackend(store.NewLocal())
	default: // memory（默认/测试）
		return &storeSet{
			courses:    store.NewCourseStore(),
			lessons:    store.NewLessonStore(),
			scenes:     store.NewSceneStore(),
			criteria:   store.NewCriterionStore(),
			blueprints: store.NewBlueprintStore(),
			examples:   store.NewExampleStore(),
			plans:      store.NewPlanStore(),
			levels:     store.NewLevelStore(),
		}, nil
	}
}

// newStoresFromBackend 用同一对象存储后端建 8 个表存储。
func newStoresFromBackend(backend store.Store) (*storeSet, error) {
	cs, err := store.NewOSSCourseStore(backend)
	if err != nil {
		return nil, err
	}
	ls, err := store.NewOSSLessonStore(backend)
	if err != nil {
		return nil, err
	}
	ss, err := store.NewOSSSceneStore(backend)
	if err != nil {
		return nil, err
	}
	cris, err := store.NewOSSCriterionStore(backend)
	if err != nil {
		return nil, err
	}
	bps, err := store.NewOSSBlueprintStore(backend)
	if err != nil {
		return nil, err
	}
	exs, err := store.NewOSSExampleStore(backend)
	if err != nil {
		return nil, err
	}
	pls, err := store.NewOSSPlanStore(backend)
	if err != nil {
		return nil, err
	}
	lvs, err := store.NewOSSLevelStore(backend)
	if err != nil {
		return nil, err
	}
	return &storeSet{
		courses:    cs,
		lessons:    ls,
		scenes:     ss,
		criteria:   cris,
		blueprints: bps,
		examples:   exs,
		plans:      pls,
		levels:     lvs,
	}, nil
}

// buildMux 组装路由（内存/OSS 共用）。
// 单一路由面：一套资源接口承担内容编辑与学员交付；服务端只出内容实体，
// 展示层组装（目录卡片、播放器 segments 等）属应用侧职责（见 qtclass src/provider）。
// 课程树三级结构：Course → Lesson → Scene，Criterion 作为课时/场景的子资源管理；
// 蓝图（章结构）、例子（计划输入）与计划（组装出的正式文本）挂在课程下。
func buildMux(auth *identity.Client, ch *handler.CourseHandler, crh *handler.CourseReadHandler, lh *handler.LessonHandler, sh *handler.SceneHandler, crith *handler.CriterionHandler, bph *handler.BlueprintHandler, exh *handler.ExampleHandler, ph *handler.PlanHandler, lvh *handler.LevelHandler) *http.ServeMux {
	mux := http.NewServeMux()
	// 读公开；写入面一律经 qtcloud-auth 核对 role=admin。
	admin := func(h http.HandlerFunc) http.HandlerFunc { return handler.RequireAdmin(auth, h) }

	// Level（学年字典：读公开，写入面经 admin 守卫）
	mux.HandleFunc(http.MethodGet+" /levels", lvh.List)
	mux.HandleFunc(http.MethodPost+" /levels", admin(lvh.Create))
	mux.HandleFunc(http.MethodGet+" /levels/{id}", lvh.Get)
	mux.HandleFunc(http.MethodPut+" /levels/{id}", admin(lvh.Update))
	mux.HandleFunc(http.MethodDelete+" /levels/{id}", admin(lvh.Delete))

	// Course
	mux.HandleFunc(http.MethodGet+" "+domain.RouteCourses, crh.List)
	mux.HandleFunc(http.MethodGet+" "+domain.RouteCourse, crh.Get)
	mux.HandleFunc(http.MethodPost+" "+domain.RouteCourses, admin(ch.Create))
	mux.HandleFunc(http.MethodPut+" "+domain.RouteCourse, admin(ch.Update))
	mux.HandleFunc(http.MethodDelete+" "+domain.RouteCourse, admin(ch.Delete))

	// Lesson（全局 + 课程子路由；按 ID 升序，建课时顺序即顺序）
	mux.HandleFunc(http.MethodGet+" "+domain.RouteLessons, lh.List)
	mux.HandleFunc(http.MethodPost+" "+domain.RouteLessons, admin(lh.Create))
	mux.HandleFunc(http.MethodGet+" "+domain.RouteLesson, lh.Get)
	mux.HandleFunc(http.MethodPut+" "+domain.RouteLesson, admin(lh.Update))
	mux.HandleFunc(http.MethodDelete+" "+domain.RouteLesson, admin(lh.Delete))
	mux.HandleFunc(http.MethodGet+" "+domain.RouteCourseLessons, lh.ListByCourse)
	mux.HandleFunc(http.MethodPost+" "+domain.RouteCourseLessons, admin(lh.CreateByCourse))

	// Scene（嵌套路由：场景作为课时的子资源）
	mux.HandleFunc(http.MethodGet+" "+domain.RouteScene, sh.Get)
	mux.HandleFunc(http.MethodPut+" "+domain.RouteScene, admin(sh.Update))
	mux.HandleFunc(http.MethodDelete+" "+domain.RouteScene, admin(sh.Delete))
	mux.HandleFunc(http.MethodGet+" "+domain.RouteLessonScenes, sh.ListByLesson)
	mux.HandleFunc(http.MethodPost+" "+domain.RouteLessonScenes, admin(sh.CreateByLesson))
	// 环节（Section，新名；与 /scenes 同存储）
	mux.HandleFunc(http.MethodGet+" /sections/{id}", sh.GetSection)
	mux.HandleFunc(http.MethodPut+" /sections/{id}", admin(sh.UpdateSection))
	mux.HandleFunc(http.MethodDelete+" /sections/{id}", admin(sh.DeleteSection))
	mux.HandleFunc(http.MethodGet+" /lessons/{lessonId}/sections", sh.ListSectionsByLesson)
	mux.HandleFunc(http.MethodPost+" /lessons/{lessonId}/sections", admin(sh.CreateSectionByLesson))

	// Criterion（验收标准：课时级与场景级子路由 + 全局清单）
	mux.HandleFunc(http.MethodGet+" "+domain.RouteCriteria, crith.ListAll)
	mux.HandleFunc(http.MethodGet+" "+domain.RouteCriterion, crith.Get)
	mux.HandleFunc(http.MethodPut+" "+domain.RouteCriterion, admin(crith.Update))
	mux.HandleFunc(http.MethodDelete+" "+domain.RouteCriterion, admin(crith.Delete))
	mux.HandleFunc(http.MethodGet+" "+domain.RouteLessonCriteria, crith.ListByLesson)
	mux.HandleFunc(http.MethodPost+" "+domain.RouteLessonCriteria, admin(crith.CreateByLesson))
	mux.HandleFunc(http.MethodGet+" "+domain.RouteSceneCriteria, crith.ListByScene)
	mux.HandleFunc(http.MethodPost+" "+domain.RouteSceneCriteria, admin(crith.CreateByScene))

	// Rubric（评分细则，Criterion 新名；与 /criteria 同存储）
	mux.HandleFunc(http.MethodGet+" /rubrics", crith.ListAllRubrics)
	mux.HandleFunc(http.MethodGet+" /rubrics/{id}", crith.GetRubric)
	mux.HandleFunc(http.MethodPut+" /rubrics/{id}", admin(crith.UpdateRubric))
	mux.HandleFunc(http.MethodDelete+" /rubrics/{id}", admin(crith.DeleteRubric))
	mux.HandleFunc(http.MethodGet+" /lessons/{lessonId}/rubrics", crith.ListRubricsByLesson)
	mux.HandleFunc(http.MethodPost+" /lessons/{lessonId}/rubrics", admin(crith.CreateRubricByLesson))
	mux.HandleFunc(http.MethodGet+" /sections/{sectionId}/rubrics", crith.ListRubricsBySection)
	mux.HandleFunc(http.MethodPost+" /sections/{sectionId}/rubrics", admin(crith.CreateRubricBySection))

	// Blueprint / Example / Plan（方案组装：蓝图 + 例子 → 计划）
	mux.HandleFunc(http.MethodGet+" /courses/{courseId}/blueprint", bph.Get)
	mux.HandleFunc(http.MethodPut+" /courses/{courseId}/blueprint", admin(bph.Put))
	mux.HandleFunc(http.MethodGet+" /courses/{courseId}/outline", bph.GetOutline)
	mux.HandleFunc(http.MethodPut+" /courses/{courseId}/outline", admin(bph.PutOutline))
	mux.HandleFunc(http.MethodGet+" /courses/{courseId}/examples", exh.List)
	mux.HandleFunc(http.MethodGet+" /courses/{courseId}/examples/{version}", exh.Get)
	mux.HandleFunc(http.MethodPut+" /courses/{courseId}/examples/{version}", admin(exh.Put))
	// 案例（Case，新名；与 /examples 同存储）
	mux.HandleFunc(http.MethodGet+" /courses/{courseId}/cases", exh.ListCases)
	mux.HandleFunc(http.MethodGet+" /courses/{courseId}/cases/{version}", exh.GetCase)
	mux.HandleFunc(http.MethodPut+" /courses/{courseId}/cases/{version}", admin(exh.PutCase))
	mux.HandleFunc(http.MethodGet+" /courses/{courseId}/prompt/{example}/{lessonId}", ph.Prompt)
	// 备课预览（新名；与 /prompt 同存储、同响应）
	mux.HandleFunc(http.MethodGet+" /courses/{courseId}/lesson-plans/preview/{case}/{lessonId}", ph.PromptPreview)
	mux.HandleFunc(http.MethodPost+" /courses/{courseId}/plans", admin(ph.Create))
	mux.HandleFunc(http.MethodGet+" /courses/{courseId}/plans", ph.List)
	// 教案（LessonPlan，新名；与 /plans 同存储）
	mux.HandleFunc(http.MethodPost+" /courses/{courseId}/lesson-plans", admin(ph.CreateLessonPlan))
	mux.HandleFunc(http.MethodGet+" /courses/{courseId}/lesson-plans", ph.ListLessonPlans)

	// Health
	mux.HandleFunc("GET /healthz", func(w http.ResponseWriter, r *http.Request) {
		w.Header().Set("Content-Type", "application/json")
		w.Write([]byte(`{"status":"ok"}`))
	})

	return mux
}
