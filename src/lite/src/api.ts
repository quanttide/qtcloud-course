/**
 * 课程服务（provider）客户端适配：客户端实现与模型在 quanttide-course 标准库，
 * 这里只注入服务基址，并负责课程清单（课程 + 各课程课时目录）的拼装。
 *
 * 课程清单、课时正文与验收标准的事实源都在课程服务，站点不再读静态 courses.json。
 * 基址优先取构建期环境变量 QTCLOUD_COURSE_API_BASE；未配置时 release 用生产域名，本地 dev 用 localhost:8080。
 */
import {
  CourseClient,
  parseCourseList,
  type Course,
  type CourseList,
  type Criterion,
  type Lesson,
  type LessonContent,
  type Scene,
} from 'quanttide-course'

export type ApiScene = Scene
export type ApiLesson = LessonContent
export type ApiCriterion = Criterion

const API_BASE = (
  import.meta.env.QTCLOUD_COURSE_API_BASE ??
  (import.meta.env.PROD ? 'https://api.quanttide.com/qtcloud-course' : 'http://localhost:8080')
).replace(/\/$/, '')

const client = new CourseClient({ baseUrl: API_BASE })

async function getJSON<T>(path: string): Promise<T> {
  const res = await fetch(`${API_BASE}${path}`, {
    headers: { Accept: 'application/json' },
  })
  if (!res.ok) {
    throw new Error(`课程服务返回 ${res.status}`)
  }
  return (await res.json()) as T
}

/** 课程清单：全部课程 + 每门课的课时目录，拼成标准 CourseList */
export async function fetchCourseList(): Promise<CourseList> {
  const courses = await getJSON<Course[]>('/courses')
  const groups = await Promise.all(
    courses.map((course) =>
      getJSON<Lesson[]>(`/courses/${encodeURIComponent(course.id)}/lessons`),
    ),
  )
  return parseCourseList({ courses, lessons: groups.flat() })
}

/** 课时详情；不存在时抛错（调用方据此展示错误） */
export function fetchLesson(lessonId: string): Promise<ApiLesson> {
  return client.fetchLesson(lessonId)
}

/** 课时下的场景，服务端已按 sortOrder 升序 */
export function fetchScenes(lessonId: string): Promise<ApiScene[]> {
  return client.fetchScenes(lessonId)
}

/** 课时级 + 场景级验收标准 */
export function fetchCriteria(lessonId: string): Promise<ApiCriterion[]> {
  return client.fetchCriteria(lessonId)
}
