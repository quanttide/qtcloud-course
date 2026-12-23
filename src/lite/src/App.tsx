import { useEffect, useState } from 'react'
import {
  coursePath,
  lessonPath,
  lessonRouteSlug,
  getCourse,
  getLesson,
  lessonsOf,
  loadCourses,
  groupByLevel,
  levelLabel,
  type CourseList,
  type Course,
  type Lesson,
  type Level,
} from './courses'
import { fetchCriteria, fetchLesson, fetchScenes, type ApiCriterion, type ApiLesson, type ApiScene } from './api'
import { LessonContentView } from 'react-quanttide-course'
import './App.css'

/** 站内路由：/ 清单、/courses/<slug> 课程页、/lessons/<课程>/<课时> 课时页（路径路由，不带 #；OSS error_document 兼底首页，深链接直开可用） */
type Route =
  | { view: 'list' }
  | { view: 'course'; name: string }
  | { view: 'lesson'; name: string; lesson: string }

function parsePath(pathname: string): Route {
  const parts = pathname.replace(/^\//, '').split('/').filter(Boolean)
  if (parts[0] === 'courses' && parts[1] && parts.length === 2) {
    return { view: 'course', name: parts[1] }
  }
  if (parts[0] === 'lessons' && parts[1]) {
    if (parts[2]) {
      return { view: 'lesson', name: parts[1], lesson: decodeURIComponent(parts[2]) }
    }
    // 缺课时段的旧链接/截断链接：回到所属课程页，不落到首页
    return { view: 'course', name: parts[1] }
  }
  return { view: 'list' }
}

function useRoute(): Route {
  const [route, setRoute] = useState<Route>(() => parsePath(window.location.pathname))
  useEffect(() => {
    const onChange = () => {
      setRoute(parsePath(window.location.pathname))
      window.scrollTo(0, 0)
    }
    window.addEventListener('popstate', onChange)
    return () => window.removeEventListener('popstate', onChange)
  }, [])
  return route
}

function CourseCard({ course, levelText }: { course: Course; levelText: string }) {
  return (
    <article className="card">
      <div className="cardTop">
        <h3>{course.title}</h3>
      </div>
      <span className="level">{levelText}</span>
      <p className="summary">{course.description}</p>
      <a className="go" href={coursePath(course.name)}>
        查看课程 →
      </a>
    </article>
  )
}

function ListPage({ list, levels }: { list: CourseList; levels: Level[] }) {
  return (
    <main className="page">
      <header className="hero">
        <h1>量潮课程云Lite</h1>
        <p>按学年依次推进，学年与顺序由课程云后台维护；点进去看全部课时。</p>
      </header>

      {groupByLevel(list, levels).map((group) => (
        <section key={group.key} aria-labelledby={`level-${group.key}`}>
          <div className="trackHead">
            <h2 id={`level-${group.key}`}>{group.label}</h2>
          </div>
          <div className="grid">
            {group.courses.map((course) => (
              <CourseCard key={course.name} course={course} levelText={group.label} />
            ))}
          </div>
        </section>
      ))}


    </main>
  )
}

function CoursePage({
  list,
  course,
  levels,
}: {
  list: CourseList
  course: Course
  levels: Level[]
}) {
  const lessons = lessonsOf(list, course)
  return (
    <main className="page">
      <nav className="crumbs">
        <a href="/">课程清单</a>
      </nav>
      <header className="detailHead">
        <div className="cardTop">
          <h1>{course.title}</h1>
        </div>
        <span className="level">{levelLabel(levels, course.level)}</span>
        <p className="summary">{course.description}</p>
      </header>

      <section aria-labelledby="lessons-title">
        <h2 id="lessons-title" className="sectionTitle">
          课时 · {lessons.length}
        </h2>
        {lessons.length > 0 ? (
          <ol className="lessons">
            {lessons.map((lesson, index) => (
              <li key={lessonRouteSlug(lesson) || index}>
                {lesson.id ? (
                  <a href={lessonPath(course.name, lesson)}>
                    <span className="no">第 {index + 1} 课</span>
                    <span className="title">{lesson.title}</span>
                    <span className="arrow">→</span>
                  </a>
                ) : (
                  <span className="lessonDisabled">
                    <span className="no">第 {index + 1} 课</span>
                    <span className="title">{lesson.title}</span>
                    <span className="emptyHint">暂无结构化正文</span>
                  </span>
                )}
              </li>
            ))}
          </ol>
        ) : (
          <p className="empty">课件还没上站——这门课还在研发，先看上面的课程介绍。</p>
        )}
      </section>
    </main>
  )
}

function LessonPage({
  course,
  lesson,
  lessons,
}: {
  course: Course
  lesson: Lesson
  lessons: Lesson[]
}) {
  const index = lessons.findIndex((item) => item.id === lesson.id)
  const prev = index > 0 ? lessons[index - 1] : undefined
  const next = index >= 0 && index < lessons.length - 1 ? lessons[index + 1] : undefined

  return (
    <main className="page lessonPage">
      <nav className="crumbs">
        <a href="/">课程清单</a> / <a href={coursePath(course.name)}>{course.title}</a>
      </nav>
      {lesson.id ? (
        <ContentLesson key={lesson.id} lessonId={lesson.id} />
      ) : (
        <>
          <header className="detailHead">
            <div className="cardTop">
              <h1>{lesson.title}</h1>
            </div>
          </header>
          <p className="empty">这个课时还没有结构化正文，稍后再来看看。</p>
        </>
      )}
      {(prev?.id || next?.id) && (
        <nav className="lessonNav" aria-label="课时导航">
          <div>
            {prev?.id && (
              <a href={lessonPath(course.name, prev)} className="lessonNavLink">
                <span className="lessonNavDir">‹ 上一课</span>
                <span className="lessonNavTitle">{prev.title}</span>
              </a>
            )}
          </div>
          <div className="lessonNavNext">
            {next?.id && (
              <a href={lessonPath(course.name, next)} className="lessonNavLink">
                <span className="lessonNavDir">下一课 ›</span>
                <span className="lessonNavTitle">{next.title}</span>
              </a>
            )}
          </div>
        </nav>
      )}
    </main>
  )
}

/** 内容实体的加载状态：正文与验收都来自课程服务 */
type ContentState =
  | { status: 'loading' }
  | { status: 'error'; message: string }
  | { status: 'ready'; lesson: ApiLesson; scenes: ApiScene[]; criteria: ApiCriterion[] }

/** 课时页：按课程服务的内容实体渲染，播放器在 react-quanttide-course 标准库。 */
function ContentLesson({ lessonId }: { lessonId: string }) {
  const [state, setState] = useState<ContentState>({ status: 'loading' })

  useEffect(() => {
    let alive = true
    Promise.all([fetchLesson(lessonId), fetchScenes(lessonId), fetchCriteria(lessonId)])
      .then(([apiLesson, scenes, criteria]) => {
        if (alive) setState({ status: 'ready', lesson: apiLesson, scenes, criteria })
      })
      .catch((error: unknown) => {
        if (alive) {
          setState({ status: 'error', message: error instanceof Error ? error.message : '课程服务不可用' })
        }
      })
    return () => {
      alive = false
    }
  }, [lessonId])

  if (state.status === 'loading') {
    return <p className="empty">正在从课程服务取课件……</p>
  }
  if (state.status === 'error') {
    return <p className="empty">课件没取到（{state.message}）。稍后刷新重试。</p>
  }

  return <LessonContentView lesson={state.lesson} scenes={state.scenes} criteria={state.criteria} />
}

function NotFound() {
  return (
    <main className="page">
      <p className="empty">没有这个页面。</p>
      <a className="preview" href="/">
        回课程清单 →
      </a>
    </main>
  )
}

/** 课程清单的加载状态：目录在 OSS，代码里没有副本可退 */
type CourseListState =
  | { status: 'loading' }
  | { status: 'error'; message: string }
  | { status: 'ready'; list: CourseList; levels: Level[] }

export default function App() {
  const route = useRoute()
  const [listState, setListState] = useState<CourseListState>({ status: 'loading' })

  useEffect(() => {
    let alive = true
    loadCourses()
      .then(({ list, levels }) => {
        if (alive) setListState({ status: 'ready', list, levels })
      })
      .catch((error: unknown) => {
        if (alive) {
          setListState({ status: 'error', message: error instanceof Error ? error.message : '网络不通' })
        }
      })
    return () => {
      alive = false
    }
  }, [])

  useEffect(() => {
    const loaded = listState.status === 'ready' ? listState.list : undefined
    const course = loaded && route.view !== 'list' ? getCourse(loaded, route.name) : undefined
    if (route.view === 'list' || !course || !loaded) {
      document.title = '量潮课程云Lite'
      return
    }
    if (route.view === 'course') {
      document.title = `${course.title} · 量潮课程云Lite`
      return
    }
    const lesson = getLesson(lessonsOf(loaded, course), route.lesson)
    document.title = lesson ? `${lesson.title} · ${course.title}` : '量潮课程云Lite'
  }, [route, listState])

  if (listState.status === 'loading') {
    return (
      <main className="page">
        <p className="empty">正在取课程清单……</p>
      </main>
    )
  }
  if (listState.status === 'error') {
    return (
      <main className="page">
        <p className="empty">课程清单没取到（{listState.message}）。稍后刷新重试。</p>
      </main>
    )
  }

  const { list, levels } = listState
  const course = route.view === 'list' ? undefined : getCourse(list, route.name)

  if (route.view === 'list') return <ListPage list={list} levels={levels} />
  if (!course) return <NotFound />
  if (route.view === 'course') return <CoursePage list={list} course={course} levels={levels} />

  const lessons = lessonsOf(list, course)
  const lesson = getLesson(lessons, route.lesson)
  return lesson ? <LessonPage course={course} lesson={lesson} lessons={lessons} /> : <NotFound />
}
