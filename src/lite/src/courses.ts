/**
 * 课程清单：模型与取法来自 quanttide-course 标准库，这里只留站内路由与落位规则。
 *
 * 目录事实源在课程服务：`GET /courses` + 各课程 `GET /courses/{id}/lessons`，
 * Studio 通过 provider 改完，Lite 刷新即可见。
 */
import {
  allCourses,
  getCourse,
  groupByLevel,
  lessonsOf,
  type Course,
  type CourseList,
  type Lesson,
  type Level,
  type LevelGroup,
} from 'quanttide-course'
import { fetchCourseList } from './api'

export { allCourses, getCourse, groupByLevel, lessonsOf }
export type { Course, CourseList, Lesson, Level, LevelGroup }

/** 课时路由键：一律使用课程服务的课时 ID（结构化正文的入口） */
export function lessonRouteSlug(lesson: Lesson): string {
  return lesson.id ?? ''
}

/** 按路由里的课时 ID 找课时；找不到返回 undefined */
export function getLesson(lessons: Lesson[], lessonSlugValue: string): Lesson | undefined {
  return lessons.find((item) => item.id === lessonSlugValue)
}

/** 从课程服务取课程与课时目录；取不到就抛给页面提示，不回退到代码里的副本 */
export function loadCourses(): Promise<CourseList> {
  return fetchCourseList()
}

/** 课程页地址（不带 #，路径路由） */
export function coursePath(name: string): string {
  return `/courses/${name}`
}

/** 课时页地址（不带 #，路径路由；课时按 ID 落到 /lessons/<课程>/<课时 ID>） */
export function lessonPath(courseName: string, lesson: Lesson): string {
  return `/lessons/${courseName}/${lesson.id ?? ''}`
}
