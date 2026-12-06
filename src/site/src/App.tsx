import './App.css'
import Courses from './Courses'
import Architecture from './Architecture'
import versions from './data/versions.json'

type Part = { name: string; scope: string; home: string }

// 页面只有三块：一句话进站、课程册点阵、内容链。平台组件收在页脚一行。
export default function App() {
  const parts = (versions as { parts: Part[] }).parts
  return (
    <main className="page">
      <header className="hero">
        <h1>量潮课程云</h1>
        <p className="lede">一门课一份正本，一路走到学员眼前。</p>
        <a className="primary" href="https://lite.course.cloud.quanttide.com/">
          进去看课 →
        </a>
      </header>

      <section>
        <h2>课程册</h2>
        <Courses />
      </section>

      <section>
        <h2>内容怎么走</h2>
        <Architecture />
      </section>

      <footer className="foot">
        {parts.map((p) => (
          <a key={p.scope} href={p.home}>
            {p.name}
          </a>
        ))}
        <a href="https://github.com/quanttide/qtcloud-course">GitHub</a>
      </footer>
    </main>
  )
}
