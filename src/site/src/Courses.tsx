import './Courses.css'
import data from './data/courses.json'

// 课程册：一屏点阵。一行一门课，一格一个课时——有几格就是几课时。
// 文字只留课名；多少由长度表达，不写数字，也不画空位。
type Row = { id: string; name: string; lessons: number; liteLessons: number }
const { generatedAt, courses } = data as { generatedAt: string; courses: Row[] }

const LITE = 'https://lite.course.cloud.quanttide.com/courses'

export default function Courses() {
  return (
    <div className="courses">
      <ul className="grid">
        {courses.map((c) => (
          <li key={c.id} className={c.lessons === 0 ? 'emptyRow' : undefined}>
            {c.liteLessons > 0 ? (
              <a className="nm on" href={`${LITE}/${c.id}`} title={`学员站 ${c.liteLessons} 课时`}>
                {c.name}
              </a>
            ) : (
              <span className="nm" title="学员站没挂课时">
                {c.name}
              </span>
            )}
            <span className="dots" aria-hidden="true">
              {Array.from({ length: c.lessons }, (_, i) => (
                <i key={i} className="dot" />
              ))}
            </span>
          </li>
        ))}
      </ul>
      <p className="legend">
        <i className="dot" /> 一格一个课时 · {generatedAt}
      </p>
    </div>
  )
}
