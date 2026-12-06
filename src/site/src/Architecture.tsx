import './Architecture.css'

// 内容怎么走：一条线四段，每段只做一件事，事实源只有一个。
const LAYERS = [
  {
    name: '内容',
    items: ['课件正本 · Markdown + 结构化课时', '场景 · 救援方案 · 验收标准'],
    hint: '唯一事实源',
  },
  {
    name: '服务',
    items: ['课程内容 API', '内容数据桶'],
    hint: '数据不进镜像，改内容不发版',
  },
  {
    name: '端',
    items: ['学员站', '课时工作台', '内容管线 CLI'],
    hint: '同一份内容，三种用法',
  },
  {
    name: '交付',
    items: ['课程站点', 'GitHub Release', 'crates.io'],
    hint: '版本各自独立',
  },
]

const ARIA = '内容链路四段：内容 → 服务 → 端 → 交付'

export default function Architecture({ compact = false }: { compact?: boolean }) {
  return (
    <div className={compact ? 'arch compact' : 'arch'} role="img" aria-label={ARIA}>
      {LAYERS.map((l) => (
        <div className="layer" key={l.name}>
          <div className="name">{l.name}</div>
          <div className="items">
            {l.items.map((i) => (
              <span className="pill" key={i}>
                {i}
              </span>
            ))}
          </div>
          <div className="hint">{l.hint}</div>
        </div>
      ))}
    </div>
  )
}
