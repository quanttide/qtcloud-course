/**
 * 课程服务（provider）客户端适配：客户端实现与模型在 quanttide-course 标准库，
 * 这里只注入站点构建期给出的服务基址，保留页面原有的函数式入口。
 *
 * 课时正文与验收标准是内容实体，事实源在课程服务；站点只负责展示。
 * 基址由构建期环境变量 VITE_API_BASE 给定（站点与 API 不同源）。
 */
import { CourseClient, type Criterion, type LessonContent, type Scene } from 'quanttide-course'

export type ApiScene = Scene
export type ApiLesson = LessonContent
export type ApiCriterion = Criterion

const client = new CourseClient({ baseUrl: import.meta.env.VITE_API_BASE ?? '' })

/** 课时详情；不存在时抛错（调用方据此退回成品课件） */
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
