import { useEffect, useState } from 'react'
import './App.css'
import Numbers from './Numbers'
import Architecture from './Architecture'
import StatusBoard from './StatusBoard'
import ReleaseEngine from './ReleaseEngine'

// 56rem 以下三张图换成紧凑版：再宽就放得下原图，再窄原图缩到看不清
const NARROW = '(max-width: 56rem)'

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
  return (
    <main className="page">
      <header className="hero">
        <h1>量潮课程云</h1>
        <p className="lede">
          一门课从一份 Markdown 正本，走到学员能直接打开看的页面。内容只写一遍，站点、工作台、命令行读的是同一份。
        </p>
        <p className="act">
          <a className="primary" href="https://lite.course.cloud.quanttide.com/">
            进去看课 →
          </a>
        </p>
      </header>

      <section>
        <h2>现在有什么</h2>
        <Numbers compact={narrow} />
      </section>

      <section>
        <h2>内容怎么走</h2>
        <Architecture compact={narrow} />
      </section>

      <section>
        <h2>各端做到哪了</h2>
        <StatusBoard compact={narrow} />
      </section>

      <section>
        <h2>版本从哪出去</h2>
        <ReleaseEngine compact={narrow} />
      </section>

      <footer className="foot">
        <span>量潮课程云 · QuantTide Course Cloud</span>
        <span>
          <a href="https://lite.course.cloud.quanttide.com/">看课</a> ·{' '}
          <a href="https://github.com/quanttide/qtcloud-course">GitHub</a>
        </span>
      </footer>
    </main>
  )
}

export default App
