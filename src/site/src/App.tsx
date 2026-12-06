import { useEffect, useState } from 'react'
import './App.css'
import Courses from './Courses'
import Architecture from './Architecture'
import versions from './data/versions.json'

// 56rem 以下内容链换紧凑版：再窄三列文字会挤成一团
const NARROW = '(max-width: 56rem)'

type Part = { name: string; scope: string; ver: string; home: string }

function useNarrow() {
  const [narrow, setNarrow] = useState(() => window.matchMedia?.(NARROW).matches ?? false)
  useEffect(() => {
    const mq = window.matchMedia?.(NARROW)
    if (!mq) return
    const on = () => setNarrow(mq.matches)
    on()
    mq.addEventListener?.('change', on)
    return () => mq.removeEventListener?.('change', on)
  }, [])
  return narrow
}

function App() {
  const narrow = useNarrow()
  const parts = (versions as { parts: Part[] }).parts
  return (
    <main className="page">
      <header className="hero">
        <h1>量潮课程云</h1>
        <p className="lede">
          一门课从一份 Markdown 正本，走到学员能直接打开看的页面。内容只写一遍，学员站、课时工作台、命令行都从这份正本取用。
        </p>
        <p className="act">
          <a className="primary" href="https://lite.course.cloud.quanttide.com/">
            进去看课 →
          </a>
        </p>
      </header>

      <section>
        <h2>课程册</h2>
        <Courses />
      </section>

      <section>
        <h2>内容怎么走</h2>
        <Architecture compact={narrow} />
      </section>

      {/* 平台组件是载体，不是被管的单元：版本与入口收在页脚一行 */}
      <footer className="foot">
        <ul className="parts">
          {parts.map((p) => (
            <li key={p.scope}>
              <a href={p.home}>{p.name}</a>
              <span className="pver">{p.ver}</span>
            </li>
          ))}
        </ul>
        <p className="links">
          <a href="https://github.com/quanttide/qtcloud-course">GitHub</a>
        </p>
      </footer>
    </main>
  )
}

export default App
