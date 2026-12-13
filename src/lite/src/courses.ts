/**
 * 课程清单：通识课程（AI 开头）先行、领域课程在后，两者是先后关系——
 * 大致对应大一与大三。每门课一个课程页，课程页列出全部课时，课时页看课件正文。
 *
 * 目录本身是业务数据，不在代码里：四段与各段的课程全部来自学员站桶根的
 * `/courses.json`（Cache-Control: no-cache），改目录只改 OSS 上那个对象，不改代码。
 */

export type Track = '通识' | '学科' | '领域' | '职业'

export interface Lesson {
  /** 课时标题：课程页列表与课时页页眉用 */
  title: string
  /** 课件路径：data/profile 下的相对路径，构建时由 scripts/sync-material.sh 搬进 public/courses */
  material: string
  /**
   * 课程服务里的课时 ID（有结构化正文的课时才有）。
   * 有它就按内容实体渲染（标题/场景/救援/验收都来自服务）；没有就退回成品课件 iframe。
   */
  lessonId?: string
}

export interface Course {
  /** 课程名：卡片标题与课程页页眉用 */
  title: string
  /** 路由用的英文短名，与课程名解耦 */
  name: string
  /** 课程阶梯：入门 / 进阶 / 高阶 / 实训 */
  level: string
  /** 课程介绍 */
  description: string
  /** 课时：按上课顺序排列，空数组表示课件还没上站 */
  lessons: Lesson[]
}

/** 四段课程轴，先后关系：通识(大一) → 学科(大二) → 领域(大三) → 职业(大四) */
export interface TrackGroup {
  track: Track
  stage: string
  note: string
  /** 这一段里的课程，按上课顺序排列；段只有一处定义，课程不再各写一遍段名 */
  courses: Course[]
}

/** 站点展示的整份清单：四段，每段挂着自己的课程 */
export interface CourseList {
  tracks: TrackGroup[]
}

/** 全部课程，按段的先后铺开 */
export function allCourses(list: CourseList): Course[] {
  return list.tracks.flatMap((group) => group.courses)
}

/** 取 OSS 上的课程清单；取不到就抛给页面提示，不回退到代码里的副本 */
export async function loadCourses(): Promise<CourseList> {
  const res = await fetch('/courses.json')
  if (!res.ok) throw new Error(`HTTP ${res.status}`)
  const data = (await res.json()) as CourseList
  if (!Array.isArray(data?.tracks) || data.tracks.some((group) => !Array.isArray(group?.courses))) {
    throw new Error('清单格式不对')
  }
  return data
}

/** 课时落位：material 是 profile 仓里的相对路径，站内按 courses/<目录>/lessons/<课时> 落位。
 * 嵌套课时（如 vibe-coding/phase1-intro/lesson1-hello-world/x.html）取课时目录名，
 * 平铺课件（如 vibe-working/hello-world.html）取文件名——与 scripts/sync-material.sh 同一套规则。
 */
export function lessonSlug(material: string): string {
  const parts = material.split('/')
  return parts.length > 2 ? parts[parts.length - 2] : parts[parts.length - 1].replace(/\.html$/, '')
}

/** 课件正文地址（站内静态文件）：路径路由下必须绝对——相对路径会按当前页 URL 解析错 */
export function materialHref(material: string): string {
  return `/courses/${material.split('/')[0]}/lessons/${lessonSlug(material)}.html`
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
export function getLesson(course: Course, lessonSlugValue: string): Lesson | undefined {
  return course.lessons.find((item) => lessonSlug(item.material) === lessonSlugValue)
}
