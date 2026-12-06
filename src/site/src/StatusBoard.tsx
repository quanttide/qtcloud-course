import './StatusBoard.css'
import data from './data/versions.json'

// 各端进度：整体版本 + 五个组件各自走到哪一步。数据与 Lite 同源（scripts/gen-versions.mjs）。
const STAGES = ['设计', '实现', '验收', '上线']

type Part = { name: string; scope: string; ver: string; stage: number }
const { product, parts } = data as { product: string; parts: Part[] }

const COL_X = 400
const COL_W = 112
const COL_GAP = 8
const ROW_Y = 150
const ROW_H = 46

// 窄屏版按 320 单位重排：版本卡占满一行，组件名与版本竖着叠在左列，进度段让到右边
const C_W = 320
const C_SEG_X = [92, 148, 204, 260]
const C_SEG_W = 50
const C_HEAD_Y = 134
const C_ROW_TOP = 148
const C_ROW_H = 46

const reached = parts.map((p) => `${p.name}到${STAGES[p.stage - 1]}`).join('、')
const ARIA = `各端进度：站点版本 v${product}；${reached}`

export default function StatusBoard({ compact = false }: { compact?: boolean }) {
  return (
    <div className="board" role="img" aria-label={ARIA}>
      {compact ? (
        <svg className="compact" viewBox={`0 0 ${C_W} ${C_ROW_TOP + (parts.length - 1) * C_ROW_H + 44}`}>
          <g className="ver">
            <rect x="0" y="8" width={C_W} height="96" rx="16" />
            <text className="verLabel" x="20" y="44">站点版本</text>
            <text className="verNum" x="18" y="86">v{product}</text>
          </g>

          {STAGES.map((s, i) => (
            <text key={s} className="head" x={C_SEG_X[i] + C_SEG_W / 2} y={C_HEAD_Y} textAnchor="middle">
              {s}
            </text>
          ))}

          {parts.map((p, i) => {
            const y = C_ROW_TOP + i * C_ROW_H
            return (
              <g key={p.scope} className={`row r${i + 1}`} style={{ animationDelay: `${0.2 + i * 0.14}s` }}>
                <text className="partName" x="0" y={y + 14}>{p.name}</text>
                <text className="partVer" x="0" y={y + 30}>{p.ver}</text>
                {STAGES.map((_, j) => (
                  <rect
                    key={j}
                    className={j < p.stage ? 'seg on' : 'seg'}
                    x={C_SEG_X[j]}
                    y={y + 9}
                    width={C_SEG_W}
                    height="16"
                    rx="8"
                    style={{ transitionDelay: `${0.3 + i * 0.14 + j * 0.06}s` }}
                  />
                ))}
              </g>
            )
          })}
        </svg>
      ) : (
        <svg viewBox={`0 0 960 ${ROW_Y + (parts.length - 1) * ROW_H + 48}`}>
          <g className="ver">
            <rect x="0" y="8" width="316" height="104" rx="18" />
            <text className="verLabel" x="26" y="46">站点版本</text>
            <text className="verNum" x="24" y="90">v{product}</text>
          </g>

          {STAGES.map((s, i) => (
            <text key={s} className="head" x={COL_X + i * (COL_W + COL_GAP) + COL_W / 2} y="52" textAnchor="middle">
              {s}
            </text>
          ))}

          {parts.map((p, i) => {
            const y = ROW_Y + i * ROW_H
            return (
              <g key={p.scope} className={`row r${i + 1}`} style={{ animationDelay: `${0.2 + i * 0.14}s` }}>
                <text className="partName" x="0" y={y + 6}>{p.name}</text>
                <text className="partVer" x="150" y={y + 6}>{p.ver}</text>
                {STAGES.map((_, j) => (
                  <rect
                    key={j}
                    className={j < p.stage ? 'seg on' : 'seg'}
                    x={COL_X + j * (COL_W + COL_GAP)}
                    y={y - 6}
                    width={COL_W}
                    height="18"
                    rx="9"
                    style={{ transitionDelay: `${0.3 + i * 0.14 + j * 0.06}s` }}
                  />
                ))}
              </g>
            )
          })}
        </svg>
      )}
    </div>
  )
}
