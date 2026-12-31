package domain

// 课程云 API 路由模板（本包定义；服务端以 Method + 常量注册路由，消费方用下方构造函数生成路径）。
const (
	// 静态资源集合路径。
	RouteCourses  = "/courses"
	RouteLessons  = "/lessons"
	RouteScenes   = "/scenes"
	RouteCriteria = "/criteria"

	// 单资源路径（{id}）。
	RouteCourse    = "/courses/{id}"
	RouteLesson    = "/lessons/{id}"
	RouteScene     = "/scenes/{id}"
	RouteCriterion = "/criteria/{id}"

	// 子资源路径。
	RouteCourseLessons  = "/courses/{courseId}/lessons"
	RouteLessonScenes   = "/lessons/{lessonId}/scenes"
	RouteLessonCriteria = "/lessons/{lessonId}/criteria"
	RouteSceneCriteria  = "/scenes/{sceneId}/criteria"
)
