/**
 * 课程清单与学年分组：模型与取法由本站在课程服务契约上维护，不再依赖旧 SDK 的
 * Level / LEVELS / groupByLevel 硬编码。
 *
 * 目录事实源在课程服务：`GET /courses` + 各课程 `GET /courses/{id}/lessons`；
 * 学年字典来自 `GET /levels`，按 `sortOrder` 升序分组，展示文案取 `label ?? key`。
 * Studio 通过 provider 改完，Lite 刷新即可见。
 */
import { fetchCourseList, fetchLevels } from './api'

/** 课程：`level` 存学年字典 key（可为空，表示未指定学年） */
export interface Course {
  id: string
  title: string
  name: string
  level: string
  description: string
}

/** 课程清单 lessons 表的一项，按 courseId 归到课程上 */
export interface Lesson {
  title: string
  /** 课程服务里的课时 ID；只有结构化正文的课时才有 */
  id?: string
  courseId: string
  content: string
}

export interface CourseList {
  courses: Course[]
  lessons: Lesson[]
}

/** 学年字典项：后台可维护，顺序即 sortOrder 升序 */
export interface Level {
  key: string
  label?: string
  sortOrder: number
  enabled?: boolean
}

/** 一段课程：学年 key、展示文案与这一年里的课程 */
export interface LevelGroup {
  key: string
  label: string
  courses: Course[]
}

/** 没有学年归属的课程归入此组（空值或字典里查不到的学年） */
export const UNSET_LEVEL_LABEL = '未指定学年'

/** 全部课程 */
export function allCourses(list: CourseList): Course[] {
  return list.courses
}

/** 按路由短名找课程；找不到返回 undefined */
export function getCourse(list: CourseList, name: string): Course | undefined {
  return allCourses(list).find((course) => course.name === name)
}

/** 这门课的课时，按课程服务下发的顺序 */
export function lessonsOf(list: CourseList, course: Course): Lesson[] {
  return list.lessons.filter((lesson) => lesson.courseId === course.id)
}

/** 学年展示文案：`label ?? key`；空值展示未指定 */
export function levelLabel(levels: Level[], key: string): string {
  const normalized = key.trim()
  if (!normalized) return UNSET_LEVEL_LABEL
  const found = levels.find((level) => level.key === normalized)
  const label = found?.label?.trim()
  return label ? label : normalized
}

/**
 * 按学年字典顺序分组；字典由后台维护，这里只按 sortOrder 升序铺开。
 * 空学年不出现在页面上；字典里查不到的学年归到末尾，不丢课程。
 */
export function groupByLevel(list: CourseList, levels: Level[]): LevelGroup[] {
  const sorted = [...levels].sort((a, b) => a.sortOrder - b.sortOrder)
  const buckets = new Map<string, Course[]>()
  for (const course of list.courses) {
    const key = course.level.trim()
    const bucket = buckets.get(key)
    if (bucket) {
      bucket.push(course)
    } else {
      buckets.set(key, [course])
    }
  }

  const groups: LevelGroup[] = []
  for (const level of sorted) {
    const courses = buckets.get(level.key)
    if (!courses) continue
    groups.push({
      key: level.key,
      label: level.label?.trim() || level.key,
      courses,
    })
    buckets.delete(level.key)
  }
  for (const [key, courses] of buckets) {
    groups.push({ key, label: levelLabel(sorted, key), courses })
  }
  return groups
}

/** 课时路由键：一律使用课程服务的课时 ID（结构化正文的入口） */
export function lessonRouteSlug(lesson: Lesson): string {
  return lesson.id ?? ''
}

/** 按路由里的课时 ID 找课时；找不到返回 undefined */
export function getLesson(lessons: Lesson[], lessonSlugValue: string): Lesson | undefined {
  return lessons.find((item) => item.id === lessonSlugValue)
}

/** 从课程服务取课程清单与学年字典；取不到就抛给页面提示，不回退到代码里的副本 */
export function loadCourses(): Promise<{ list: CourseList; levels: Level[] }> {
  return Promise.all([fetchCourseList(), fetchLevels()]).then(([list, levels]) => ({
    list,
    levels,
  }))
}

/** 课程页地址（不带 #，路径路由） */
export function coursePath(name: string): string {
  return `/courses/${name}`
}

/** 课时页地址（不带 #，路径路由；课时按 ID 落到 /lessons/<课程>/<课时 ID>） */
export function lessonPath(courseName: string, lesson: Lesson): string {
  return `/lessons/${courseName}/${lesson.id ?? ''}`
}
