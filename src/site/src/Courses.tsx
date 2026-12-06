import './Courses.css'
import data from './data/courses.json'

// 课程册：课程云管的单元是课程，这一屏逐门课交代有多少课时、多少场景、学员点哪进去。
type Row = { id: string; name: string; lessons: number; scenes: number; liteLessons: number }
const { generatedAt, courses } = data as { generatedAt: string; courses: Row[] }

const LITE = 'https://lite.course.cloud.quanttide.com/courses'

const inService = courses.filter((c) => c.lessons > 0).length
const onLite = courses.filter((c) => c.liteLessons > 0).length
const ARIA = `课程册：${courses.length} 门课程，服务里排了课时的 ${inService} 门，学员站挂上课时的 ${onLite} 门`

export default function Courses() {
  return (
    <div className="courses" role="img" aria-label={ARIA}>
      <p className="summary">
        {courses.length} 门课程，服务里排了课时的 {inService} 门，学员站挂上课时的 {onLite} 门。
      </p>
      <ul className="rows">
        {courses.map((c) => (
          <li key={c.id} className={c.lessons === 0 ? 'row empty' : 'row'}>
            <span className="nm">{c.name}</span>
            <span className="num">
              {c.lessons} 课时 · {c.scenes} 场景
            </span>
            {c.liteLessons > 0 ? (
              <a className="go" href={`${LITE}/${c.id}`}>
                学员站 {c.liteLessons} 课时 →
              </a>
            ) : (
              <span className="off">学员站没挂课时</span>
            )}
          </li>
        ))}
      </ul>
      <p className="note">
        课时与场景取自 {generatedAt} 课程服务返回；学员站课时含成品课件（课件整页嵌入，服务里没有对应实体），故两列不必相等。
      </p>
    </div>
  )
}
