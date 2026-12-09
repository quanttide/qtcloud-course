import { useEffect, useState } from 'react'
import {
  coursePath,
  lessonPath,
  materialHref,
  getCourse,
  getLesson,
  loadCatalog,
  type Catalog,
  type Course,
  type Lesson,
} from './courses'
import { fetchCriteria, fetchLesson, fetchScenes, type ApiCriterion, type ApiLesson, type ApiScene } from './api'
import { Markdown } from './Markdown'
import versions from './data/versions.json'
import './App.css'

/** 站点与学员站各自的版本：与课程站点同源（scripts/gen-versions.mjs 写这一份），不在两处手抄 */
const PART_VER = Object.fromEntries(
  (versions as { parts: { scope: string; ver: string }[] }).parts.map((p) => [p.scope, p.ver]),
)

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

function ListPage({ catalog }: { catalog: Catalog }) {
  return (
    <main className="page">
      <header className="hero">
        <h1>量潮课程云 · 课程清单</h1>
        <p>通识、学科、领域、职业四段依次推进，段与段是先后关系；每门课标着上线状态，点进去看全部课时。</p>
      </header>

      {catalog.tracks.map((group) => (
        <section key={group.track} aria-labelledby={`track-${group.track}`}>
          <div className="trackHead">
            <h2 id={`track-${group.track}`}>
              {group.track}课程 · {group.stage}
            </h2>
            <p>{group.note}</p>
          </div>
          <div className="grid">
            {catalog.courses
              .filter((course) => course.track === group.track)
              .map((course) => (
                <CourseCard key={course.name} course={course} />
              ))}
          </div>
        </section>
      ))}

      <footer className="foot">
        <span>学员站 v{PART_VER.lite}</span>
        <a href="https://course.cloud.quanttide.com/">课程站点 v{PART_VER.site} →</a>
      </footer>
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
      {lesson.lessonId ? (
        <ContentLesson key={lesson.lessonId} lessonId={lesson.lessonId} />
      ) : (
        <>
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
        </>
      )}
    </main>
  )
}

/** 内容实体的加载状态：正文与验收都来自课程服务 */
type ContentState =
  | { status: 'loading' }
  | { status: 'error'; message: string }
  | { status: 'ready'; lesson: ApiLesson; scenes: ApiScene[]; criteria: ApiCriterion[] }

/** 课时页：按课程服务的内容实体渲染。一次只出现一个场景，做完点下一步。 */
function ContentLesson({ lessonId }: { lessonId: string }) {
  const [state, setState] = useState<ContentState>({ status: 'loading' })
  const [step, setStep] = useState(0)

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

  const { lesson, scenes, criteria } = state
  const criteriaById = new Map(criteria.map((item) => [item.id, item]))
  const lessonCriteria = criteria.filter((item) => !item.sceneId)

  // step 走完所有场景后进入收尾屏（第 scenes.length + 1 屏）
  const total = scenes.length
  const scene = step < total ? scenes[step] : undefined
  const finished = step >= total

  const sceneCriteria = (scene?.criteria ?? [])
    .map((id) => criteriaById.get(id))
    .filter((item): item is ApiCriterion => item !== undefined)

  return (
    <article className="contentLesson">
      <header className="detailHead">
        <h1>{lesson.title}</h1>
        {lesson.description ? <p className="summary">{lesson.description}</p> : null}
        <div className="progress" aria-label={`第 ${Math.min(step + 1, total)} 步，共 ${total} 步`}>
          <div className="bar">
            {scenes.map((item, i) => (
              <span key={item.id} className={i <= step ? 'dot on' : 'dot'} />
            ))}
          </div>
          <span className="count">
            {finished ? '收尾' : `第 ${step + 1} / ${total} 步`}
          </span>
        </div>
      </header>

      {scene ? (
        <section className="scene">
          <h2>
            <span className="no">第 {scene.sortOrder ?? step + 1} 步</span>
            {scene.title}
          </h2>
          {scene.videoUrl ? (
            <video className="sceneVideo" src={scene.videoUrl} controls preload="metadata" />
          ) : null}
          {scene.body ? (
            <div className="body">
              <Markdown text={scene.body} />
            </div>
          ) : null}
          {scene.steps && scene.steps.length > 0 ? (
            <ol className="steps">
              {scene.steps.map((one) => (
                <li key={one.order}>{one.content}</li>
              ))}
            </ol>
          ) : null}
          {scene.verifyTip ? <p className="verify">做完怎么确认：{scene.verifyTip}</p> : null}
          {scene.fallback ? (
            <aside className="fallback">
              <strong>卡住了 · {scene.fallback.title}</strong>
              <p>{scene.fallback.description}</p>
            </aside>
          ) : null}
          {sceneCriteria.length > 0 ? (
            <ul className="criteria">
              {sceneCriteria.map((item) => (
                <li key={item.id}>{item.title}</li>
              ))}
            </ul>
          ) : null}
        </section>
      ) : (
        <section className="acceptance" aria-labelledby="acceptance-title">
          <h2 id="acceptance-title">这一课怎么算做完</h2>
          {lessonCriteria.length > 0 ? (
            <ul className="criteria">
              {lessonCriteria.map((item) => (
                <li key={item.id}>{item.title}</li>
              ))}
            </ul>
          ) : (
            <p className="verify">这一课没有单独的验收标准，做完最后一个场景就算完成。</p>
          )}
          {lesson.method ? <p className="method">判定方式：{lesson.method}</p> : null}
          {lesson.onFail ? <p className="method">没过怎么办：{lesson.onFail}</p> : null}
        </section>
      )}

      <nav className="pager">
        <button type="button" className="ghost" onClick={() => setStep(step - 1)} disabled={step === 0}>
          ← 上一步
        </button>
        {finished ? (
          <button type="button" className="primary" onClick={() => setStep(0)}>
            从头再看一遍
          </button>
        ) : (
          <button type="button" className="primary" onClick={() => setStep(step + 1)}>
            {step + 1 === total ? '做完这一步，看验收 →' : '做完这一步，下一步 →'}
          </button>
        )}
      </nav>
    </article>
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

/** 课程清单的加载状态：目录在 OSS，代码里没有副本可退 */
type CatalogState =
  | { status: 'loading' }
  | { status: 'error'; message: string }
  | { status: 'ready'; catalog: Catalog }

export default function App() {
  const route = useRoute()
  const [catalogState, setCatalogState] = useState<CatalogState>({ status: 'loading' })

  useEffect(() => {
    let alive = true
    loadCatalog()
      .then((catalog) => {
        if (alive) setCatalogState({ status: 'ready', catalog })
      })
      .catch((error: unknown) => {
        if (alive) {
          setCatalogState({ status: 'error', message: error instanceof Error ? error.message : '网络不通' })
        }
      })
    return () => {
      alive = false
    }
  }, [])

  useEffect(() => {
    const catalog = catalogState.status === 'ready' ? catalogState.catalog : undefined
    const course = catalog && route.view !== 'list' ? getCourse(catalog, route.slug) : undefined
    if (route.view === 'list' || !course) {
      document.title = '量潮课程云 · 课程清单'
      return
    }
    if (route.view === 'course') {
      document.title = `${course.name} · 量潮课程云`
      return
    }
    const lesson = getLesson(course, route.lesson)
    document.title = lesson ? `${lesson.title} · ${course.name}` : '量潮课程云 · 课程清单'
  }, [route, catalogState])

  if (catalogState.status === 'loading') {
    return (
      <main className="page">
        <p className="empty">正在取课程清单……</p>
      </main>
    )
  }
  if (catalogState.status === 'error') {
    return (
      <main className="page">
        <p className="empty">课程清单没取到（{catalogState.message}）。稍后刷新重试。</p>
      </main>
    )
  }

  const { catalog } = catalogState
  const course = route.view === 'list' ? undefined : getCourse(catalog, route.slug)

  if (route.view === 'list') return <ListPage catalog={catalog} />
  if (!course) return <NotFound />
  if (route.view === 'course') return <CoursePage course={course} />

  const lesson = getLesson(course, route.lesson)
  return lesson ? <LessonPage course={course} lesson={lesson} /> : <NotFound />
}
