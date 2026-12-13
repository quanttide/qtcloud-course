/**
 * 课程清单：通识课程（AI 开头）先行、领域课程在后，两者是先后关系——
 * 大致对应大一与大三。每门课一个课程页，课程页列出全部课时，课时页看课件正文。
 *
 * 目录本身是业务数据，不在代码里：全部课程来自学员站桶根的
 * `/courses.json`（Cache-Control: no-cache），改目录只改 OSS 上那个对象，不改代码。
 */

/** 课程所在的一段，先后关系：通识 → 学科 → 领域 → 职业 */
export type Level = '通识' | '学科' | '领域' | '职业'

/** 段的先后顺序：清单里只写每门课属于哪一段，页面按这个顺序铺开 */
export const LEVELS: Level[] = ['通识', '学科', '领域', '职业']

export interface Lesson {
  /** 课时标题：课程页列表与课时页页眉用 */
  title: string
  /** 课时 ID（课程服务里的那个，有结构化正文的课时才有）；按内容实体渲染时用它 */
  id?: string
  /** 所属课程的 ID（清单里的外键） */
  courseId: string
  /** 课件路径：data/profile 下的相对路径，构建时由 scripts/sync-material.sh 搬进 public/courses */
  content: string
}

export interface Course {
  /** 课程 ID：UUID，跨系统认课用，与路由短名分开 */
  id: string
  /** 课程名：卡片标题与课程页页眉用 */
  title: string
  /** 路由用的英文短名，与课程名解耦 */
  name: string
  /** 这一段课在哪个段：通识 / 学科 / 领域 / 职业 */
  level: Level
  /** 课程介绍 */
  description: string
  // 课时不写在课程上：清单里是两张表，按 courseId 取（见 lessonsOf）
}

/** 一段课：段名与段里的课程，页面按 LEVELS 的顺序铺开 */
export interface LevelGroup {
  level: Level
  courses: Course[]
}

/** 站点展示的整份清单：课程与课时两张表，课时按 courseId 认亲 */
export interface CourseList {
  courses: Course[]
  lessons: Lesson[]
}

/** 这门课的课时，按清单里的顺序 */
export function lessonsOf(list: CourseList, course: Course): Lesson[] {
  return list.lessons.filter((lesson) => lesson.courseId === course.id)
}

/** 全部课程 */
export function allCourses(list: CourseList): Course[] {
  return list.courses
}

/** 按段的先后分组；空段不出现在页面上 */
export function groupByLevel(list: CourseList): LevelGroup[] {
  return LEVELS.map((level) => ({
    level,
    courses: list.courses.filter((course) => course.level === level),
  })).filter((group) => group.courses.length > 0)
}

/** 取 OSS 上的课程清单；取不到就抛给页面提示，不回退到代码里的副本 */
export async function loadCourses(): Promise<CourseList> {
  const res = await fetch('/courses.json')
  if (!res.ok) throw new Error(`HTTP ${res.status}`)
  const data = (await res.json()) as CourseList
  if (!Array.isArray(data?.courses) || !Array.isArray(data?.lessons)) {
    throw new Error('清单格式不对')
  }
  return data
}

/** 课时落位：content 是 profile 仓里的相对路径，站内按 courses/<目录>/lessons/<课时> 落位。
 * 嵌套课时（如 vibe-coding/phase1-intro/lesson1-hello-world/x.html）取课时目录名，
 * 平铺课件（如 vibe-working/hello-world.html）取文件名——与 scripts/sync-material.sh 同一套规则。
 */
export function lessonSlug(content: string): string {
  const parts = content.split('/')
  return parts.length > 2 ? parts[parts.length - 2] : parts[parts.length - 1].replace(/\.html$/, '')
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

export function getCourse(list: CourseList, name: string): Course | undefined {
  return allCourses(list).find((course) => course.name === name)
}

/** 按路由里的课时 slug 找课时；找不到返回 undefined */
export function getLesson(lessons: Lesson[], lessonSlugValue: string): Lesson | undefined {
  return lessons.find((item) => lessonSlug(item.content) === lessonSlugValue)
}
