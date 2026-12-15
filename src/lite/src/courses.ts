/**
 * 课程清单：模型与取法来自 quanttide-course 标准库，这里只留站内路由与落位规则。
 *
 * 目录本身是业务数据，不在代码里：全部课程来自学员站桶根的
 * `/courses.json`（Cache-Control: no-cache），改目录只改 OSS 上那个对象，不改代码。
 */
import {
  allCourses,
  getCourse,
  getLesson,
  groupByLevel,
  lessonSlug,
  lessonsOf,
  loadCourseList,
  type Course,
  type CourseList,
  type Lesson,
  type Level,
  type LevelGroup,
} from 'quanttide-course'

export { allCourses, getCourse, getLesson, groupByLevel, lessonSlug, lessonsOf }
export type { Course, CourseList, Lesson, Level, LevelGroup }

/** 取 OSS 上的课程清单；取不到就抛给页面提示，不回退到代码里的副本 */
export function loadCourses(): Promise<CourseList> {
  return loadCourseList('/courses.json')
}

/** 课件正文地址（站内静态文件）：路径路由下必须绝对——相对路径会按当前页 URL 解析错 */
export function contentHref(content: string): string {
  return `/courses/${content.split('/')[0]}/lessons/${lessonSlug(content)}.html`
}

/** 课程页地址（不带 #，路径路由） */
export function coursePath(name: string): string {
  return `/courses/${name}`
}

/** 课时页地址（不带 #，路径路由；走 /lessons/ 前缀，与课件目录 /courses/<目录>/lessons/ 错开——preview 的 sirv 会把同形路径猜成 .html 课件文件） */
export function lessonPath(slug: string, material: string): string {
  return `/lessons/${slug}/${lessonSlug(material)}`
}
