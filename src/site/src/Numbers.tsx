import './Numbers.css'
import content from './data/content.json'

// 真实数字：先给能核对的量，不给规划值。
const { measuredAt, figures } = content as {
  measuredAt: string
  figures: { value: number; label: string }[]
}

const ARIA = `课程内容规模：${figures.map((f) => `${f.value} ${f.label}`).join('、')}`

export default function Numbers({ compact = false }: { compact?: boolean }) {
  return (
    <div className={compact ? 'figures compact' : 'figures'} role="img" aria-label={ARIA}>
      {figures.map((f) => (
        <div className="figure" key={f.label}>
          <b>{f.value}</b>
          <span>{f.label}</span>
        </div>
      ))}
      <p className="note">数字取自 {measuredAt} 课程服务返回，不是规划值。</p>
    </div>
  )
}
