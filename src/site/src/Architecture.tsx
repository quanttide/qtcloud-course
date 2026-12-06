import './Architecture.css'

// 内容怎么走：三段，每段只做一件事，事实源只有一个。
// 只写服务里真有的东西——场景实体现在有 title / slug / verifyTip / videoUrl / choices，
// 没有正文与救援方案字段；验收标准挂在课时级（11 条），不是场景级。
const LAYERS = [
  {
    name: '内容',
    items: ['课件正本 · index.md + index.json', '课时 · 场景 · 验收标准'],
    hint: '唯一事实源',
  },
  {
    name: '服务',
    items: ['课程内容 API', '内容数据桶 OSS'],
    hint: '数据不进镜像，改内容不发版',
  },
  {
    name: '端',
    items: ['学员站', '课时工作台', '内容管线 CLI'],
    hint: '同一份正本，三种取用',
  },
]

const ARIA = '内容链路三段：内容 → 服务 → 端'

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
