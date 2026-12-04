import { useEffect, useState } from 'react'
import {
  courses,
  tracks,
  coursePath,
  lessonPath,
  materialHref,
  lessonSlug,
  getCourse,
  type Course,
  type Lesson,
} from './courses'
import './App.css'

/** 站内路由：/ 清单、/courses/<slug> 课程页、/lessons/<课程>/<课时> 课时页（路径路由，不带 #；OSS error_document 兼底首页，深链接直开可用） */
type Route =
  | { view: 'list' }
  | { view: 'course'; slug: string }
  | { view: 'lesson'; slug: string; lesson: string }

function parsePath(pathname: string): Route {
  const parts = pathname.replace(/^\//, '').split('/').filter(Boolean)
  if (parts[0] === 'courses' && parts[1] && parts.length === 2) {
    return { view: 'course', slug: parts[1] }
  }
  if (parts[0] === 'lessons' && parts[1] && parts[2]) {
    return { view: 'lesson', slug: parts[1], lesson: decodeURIComponent(parts[2]) }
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

function StatusBadge({ online }: { online: boolean }) {
  return (
    <span className={online ? 'badge online' : 'badge wip'}>
      {online ? '已上线' : '研发中'}
    </span>
  )
}

function CourseCard({ course }: { course: Course }) {
  return (
    <article className="card">
      <div className="cardTop">
        <h3>{course.name}</h3>
        <StatusBadge online={course.online} />
      </div>
      <span className="level">{course.level}</span>
      <p className="audience">{course.audience}</p>
      <p className="summary">{course.summary}</p>
      <div className="modules">
        {course.modules.map((module) => (
          <span key={module} className="module">
            {module}
          </span>
        ))}
      </div>
      <a className="go" href={coursePath(course.slug)}>
        查看课程（{course.lessons.length} 课时）→
      </a>
    </article>
  )
}

function ListPage() {
  return (
    <main className="page">
      <header className="hero">
        <h1>量潮课程云 · 课程清单</h1>
        <p>通识、学科、领域、职业四段依次推进，段与段是先后关系；每门课标着上线状态，点进去看全部课时。</p>
      </header>

      {tracks.map((group) => (
        <section key={group.track} aria-labelledby={`track-${group.track}`}>
          <div className="trackHead">
            <h2 id={`track-${group.track}`}>
              {group.track}课程 · {group.stage}
            </h2>
            <p>{group.note}</p>
          </div>
          <div className="grid">
            {courses
              .filter((course) => course.track === group.track)
              .map((course) => (
                <CourseCard key={course.name} course={course} />
              ))}
          </div>
        </section>
      ))}
    </main>
  )
}

function CoursePage({ course }: { course: Course }) {
  return (
    <main className="page">
      <nav className="crumbs">
        <a href="/">课程清单</a>
      </nav>
      <header className="detailHead">
        <div className="cardTop">
          <h1>{course.name}</h1>
          <StatusBadge online={course.online} />
        </div>
        <span className="level">{course.level}</span>
        <p className="audience">{course.audience}</p>
        <p className="summary">{course.summary}</p>
        <div className="modules">
          {course.modules.map((module) => (
            <span key={module} className="module">
              {module}
            </span>
          ))}
        </div>
      </header>

      <section aria-labelledby="lessons-title">
        <h2 id="lessons-title" className="sectionTitle">
          课时 · {course.lessons.length}
        </h2>
        {course.lessons.length > 0 ? (
          <ol className="lessons">
            {course.lessons.map((lesson, index) => (
              <li key={lesson.material}>
                <a href={lessonPath(course.slug, lesson.material)}>
                  <span className="no">第 {index + 1} 课</span>
                  <span className="title">{lesson.title}</span>
                  <span className="arrow">→</span>
                </a>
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

function LessonPage({ course, lesson }: { course: Course; lesson: Lesson }) {
  const href = materialHref(lesson.material)
  return (
    <main className="page lessonPage">
      <nav className="crumbs">
        <a href="/">课程清单</a> / <a href={coursePath(course.slug)}>{course.name}</a>
      </nav>
      <header className="detailHead">
        <div className="cardTop">
          <h1>{lesson.title}</h1>
          <StatusBadge online={course.online} />
        </div>
        <a className="preview" href={href} target="_blank" rel="noopener">
          新窗口打开课件 →
        </a>
      </header>
      <iframe className="lessonFrame" src={href} title={lesson.title} />
    </main>
  )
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

export default function App() {
  const route = useRoute()
  const course = route.view === 'list' ? undefined : getCourse(route.slug)

  useEffect(() => {
    if (route.view === 'list' || !course) {
      document.title = '量潮课程云 · 课程清单'
      return
    }
    if (route.view === 'course') {
      document.title = `${course.name} · 量潮课程云`
      return
    }
    const lesson = course.lessons.find((item) => lessonSlug(item.material) === route.lesson)
    document.title = lesson ? `${lesson.title} · ${course.name}` : '量潮课程云 · 课程清单'
  }, [route, course])

  if (route.view === 'list') return <ListPage />
  if (!course) return <NotFound />
  if (route.view === 'course') return <CoursePage course={course} />

  const lesson = course.lessons.find((item) => lessonSlug(item.material) === route.lesson)
  return lesson ? <LessonPage course={course} lesson={lesson} /> : <NotFound />
}
