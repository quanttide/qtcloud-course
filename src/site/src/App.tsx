import './App.css'
import Anatomy from './Anatomy'

// 宣传站只有三样东西：一句话、一张结构图、一个入口。
export default function App() {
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
        <h2>一门课</h2>
        <Anatomy />
      </section>
    </main>
  )
}
