import './Anatomy.css'

// 一门课长什么样：课程装课时，课时装场景，验收标准挂在课时上。
// 宣传站讲结构，不列具体课程——具体课程在学员站。
const LESSONS = [4, 3, 2]

const ARIA = '一门课由课时组成，课时由场景组成，验收标准挂在课时上'

export default function Anatomy() {
  return (
    <div className="anatomy" role="img" aria-label={ARIA}>
      <div className="course">
        <span className="tag">课程</span>
        <div className="lessons">
          {LESSONS.map((n, i) => (
            <div className="lesson" key={i}>
              <span className="tag">课时</span>
              <div className="scenes">
                {Array.from({ length: n }, (_, j) => (
                  <i key={j} className="scene" />
                ))}
              </div>
            </div>
          ))}
        </div>
      </div>
      <p className="criteria">
        <svg className="check" viewBox="0 0 12 10" aria-hidden="true">
          <path d="M1 5.6 L4.3 8.6 L11 1.4" fill="none" stroke="#b39a63" strokeWidth="1.9" strokeLinecap="round" strokeLinejoin="round" />
        </svg>
        验收标准
      </p>
    </div>
  )
}
