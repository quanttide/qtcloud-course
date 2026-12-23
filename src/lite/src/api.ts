/**
 * 课程服务（provider）客户端适配：课时内容客户端复用 quanttide-course 标准库；
 * 课程清单（课程 + 各课程课时目录）与学年字典直接按 provider 契约读取并在本端校验形状。
 *
 * 课程清单、课时正文与验收标准的事实源都在课程服务，站点不再读静态 courses.json。
 * 基址优先取构建期环境变量 QTCLOUD_COURSE_API_BASE；未配置时 release 用生产域名，本地 dev 用 localhost:8080。
 */
import {
  CourseClient,
  type Criterion,
  type LessonContent,
  type Scene,
} from 'quanttide-course'
import type { Course, CourseList, Lesson, Level } from './courses'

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

function expectArray(value: unknown, what: string): unknown[] {
  if (!Array.isArray(value)) {
    throw new Error(`${what}格式不对`)
  }
  return value
}

function parseLevels(data: unknown): Level[] {
  return expectArray(data, '学年字典')
    .filter((item): item is Record<string, unknown> => typeof item === 'object' && item !== null)
    .map((item) => ({
      key: typeof item.key === 'string' ? item.key : '',
      label: typeof item.label === 'string' ? item.label : undefined,
      sortOrder: typeof item.sortOrder === 'number' ? item.sortOrder : 0,
      enabled: typeof item.enabled === 'boolean' ? item.enabled : undefined,
    }))
    .filter((level) => level.key !== '')
    .sort((a, b) => a.sortOrder - b.sortOrder)
}

/** 学年字典：后台可维护的学年顺序与展示文案 */
export async function fetchLevels(): Promise<Level[]> {
  return parseLevels(await getJSON<unknown>('/levels'))
}

/** 课程清单：全部课程 + 每门课的课时目录 */
export async function fetchCourseList(): Promise<CourseList> {
  const courses = expectArray(await getJSON<unknown>('/courses'), '课程清单') as Course[]
  const groups = await Promise.all(
    courses.map((course) =>
      getJSON<Lesson[]>(`/courses/${encodeURIComponent(course.id)}/lessons`),
    ),
  )
  return { courses, lessons: groups.flat() }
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
