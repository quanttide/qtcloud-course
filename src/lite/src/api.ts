/**
 * 课程服务（provider）客户端。
 *
 * 课时正文与验收标准是内容实体，事实源在课程服务；站点只负责展示。
 * 基址由构建期环境变量 VITE_API_BASE 给定（站点与 API 不同源）。
 */

export interface ApiScene {
  id: string
  lessonId: string
  title?: string
  slug?: string
  /** 场景正文（Markdown；视频场景为空） */
  body?: string
  sortOrder?: number
  videoUrl?: string
  steps?: { order: number; content: string }[]
  verifyTip?: string
  /** 做不下去时的救援方案 */
  fallback?: { title: string; description: string }
  criteria?: string[]
}

export interface ApiLesson {
  id: string
  courseId: string
  title: string
  description?: string
  sortOrder?: number
  status?: string
  method?: string
  onFail?: string
  criteria?: string[]
}

export interface ApiCriterion {
  id: string
  lessonId: string
  sceneId?: string
  title: string
  description: string
}

const BASE = (import.meta.env.VITE_API_BASE ?? '').replace(/\/$/, '')

async function getJSON<T>(path: string): Promise<T> {
  const res = await fetch(`${BASE}${path}`, { headers: { Accept: 'application/json' } })
  if (!res.ok) {
    throw new Error(`课程服务返回 ${res.status}`)
  }
  return (await res.json()) as T
}

/** 课时详情；不存在时抛错（调用方据此退回成品课件） */
export function fetchLesson(lessonId: string): Promise<ApiLesson> {
  return getJSON<ApiLesson>(`/lessons/${encodeURIComponent(lessonId)}`)
}

/** 课时下的场景，服务端已按 sortOrder 升序 */
export function fetchScenes(lessonId: string): Promise<ApiScene[]> {
  return getJSON<ApiScene[]>(`/lessons/${encodeURIComponent(lessonId)}/scenes`)
}

/** 课时级 + 场景级验收标准 */
export function fetchCriteria(lessonId: string): Promise<ApiCriterion[]> {
  return getJSON<ApiCriterion[]>(`/lessons/${encodeURIComponent(lessonId)}/criteria`)
}
