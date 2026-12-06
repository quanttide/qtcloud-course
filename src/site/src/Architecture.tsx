import './Architecture.css'

// 内容怎么走：三个节点一条线。文字只留节点名，箭头与连线表示流向。
const NODES = [
  { name: '内容正本', detail: 'index.md + index.json' },
  { name: '课程服务', detail: 'API + 内容桶' },
  { name: '学员站 · 工作台 · 命令行', detail: '' },
]

const ARIA = '内容链路：内容正本 → 课程服务 → 学员站、工作台、命令行'

export default function Architecture() {
  return (
    <div className="flow" role="img" aria-label={ARIA}>
      {NODES.map((n, i) => (
        <div className="node" key={n.name}>
          <span className="dot" />
          <span className="label">{n.name}</span>
          {n.detail && <span className="detail">{n.detail}</span>}
          {i < NODES.length - 1 && <span className="wire" aria-hidden="true" />}
        </div>
      ))}
    </div>
  )
}
