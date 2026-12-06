import { useEffect, useState } from 'react'
import './ReleaseEngine.css'

// 图自己说话：确定的四站用实线，还没定先后的两端用虚线
const PHASES = 5
const DUR = 1900

// 窄屏版按 320 单位竖排：四站依次往下走，未定的两端仍在最下方成对出现
const C_W = 320
const C_CARD_X = 30
const C_CARD_W = 260
const C_CARD_H = 76
const C_STATION_Y = [6, 110, 214, 318]
const C_GHOST_Y = 426
const C_H = 492

type Station = { cls: string; idx: string; name: string; y: number }

const C_STATIONS: Station[] = [
  { cls: 's0', idx: '0', name: 'GitHub Release', y: C_STATION_Y[0] },
  { cls: 's1', idx: '1', name: '课程站点', y: C_STATION_Y[1] },
  { cls: 's21', idx: '2.1', name: '学员站', y: C_STATION_Y[2] },
  { cls: 's22', idx: '2.2', name: '内容管线', y: C_STATION_Y[3] },
]

export default function ReleaseEngine({ compact = false }: { compact?: boolean }) {
  const [phase, setPhase] = useState(0)

  useEffect(() => {
    const still = window.matchMedia?.('(prefers-reduced-motion: reduce)').matches ?? false
    const id = window.setTimeout(() => setPhase(still ? PHASES : 1), 450)
    return () => window.clearTimeout(id)
  }, [])

  useEffect(() => {
    if (phase < 1 || phase >= PHASES) return
    const id = window.setTimeout(() => setPhase((p) => p + 1), DUR)
    return () => window.clearTimeout(id)
  }, [phase])

  return (
    <div
      className="engine"
      data-phase={phase}
      role="img"
      aria-label="发布顺序：第 0 站 GitHub Release 出制品；第 1 站课程站点先上；第 2.1 站学员站；第 2.2 站内容管线进 crates.io。之后课时工作台的 Windows 与 Mac 桌面版都要发，但还没开始"
    >
      {compact ? (
        <svg className="compact" viewBox={`0 0 ${C_W} ${C_H}`}>
          {/* 确定的连线：站与站之间直下 */}
          <path className="wire w1" d="M160 82 L160 110" />
          <path className="wire w2" d="M160 186 L160 214" />
          <path className="wire w3" d="M160 290 L160 318" />

          {C_STATIONS.map((s) => (
            <g key={s.cls} className={`st ${s.cls}`}>
              <rect className="card" x={C_CARD_X} y={s.y} width={C_CARD_W} height={C_CARD_H} rx="16" />
              <text className="idx" x={C_CARD_X + 18} y={s.y + 26}>{s.idx}</text>
              <text className="name" x={C_W / 2} y={s.y + 48} textAnchor="middle">{s.name}</text>
              <circle className="dot" cx={C_W / 2} cy={s.y + 62} r="7" />
              {s.cls === 's21' && <circle className="ring" cx={C_W / 2} cy={s.y + 48} r="26" />}
            </g>
          ))}

          {/* 未定的两支：虚线，不给编号 */}
          <path className="ghost g1" d="M160 394 L160 410 L66 410 L66 426" />
          <path className="ghost g2" d="M160 394 L160 410 L254 410 L254 426" />
          <path className="ghost g3" d="M130 454 L190 454" />
          <circle className="qmark" cx="160" cy="454" r="13" />
          <text className="qglyph" x="160" y="460" textAnchor="middle">?</text>

          <g className="st win">
            <rect className="card ghostCard" x="2" y={C_GHOST_Y} width="128" height="56" rx="14" />
            <text className="name" x="66" y={C_GHOST_Y + 34} textAnchor="middle">Windows</text>
          </g>

          <g className="st mac">
            <rect className="card ghostCard" x="190" y={C_GHOST_Y} width="128" height="56" rx="14" />
            <text className="name" x="254" y={C_GHOST_Y + 34} textAnchor="middle">Mac</text>
          </g>

          {/* 人只在这一处过手 */}
          <path className="cursor" d="M0 0 l0 20 l5 -4 l4 8 l4 -2 l-4 -8 l6 0 z" />
        </svg>
      ) : (
        <svg viewBox="0 0 968 392">
          {/* 0 站 */}
          <g className="st s0">
            <rect className="card" x="20" y="152" width="182" height="88" rx="16" />
            <text className="idx" x="40" y="182">0</text>
            <text className="name" x="111" y="200" textAnchor="middle">GitHub Release</text>
            <circle className="dot" cx="111" cy="222" r="7" />
          </g>

          {/* 确定的连线 */}
          <path className="wire w1" d="M202 178 C258 178, 250 96, 296 96" />
          <path className="wire w2" d="M202 216 C258 216, 250 296, 296 296" />
          <path className="wire w3" d="M466 296 L520 296" />

          {/* 1 站 */}
          <g className="st s1">
            <rect className="card" x="296" y="52" width="170" height="88" rx="16" />
            <text className="idx" x="316" y="82">1</text>
            <text className="name" x="381" y="100" textAnchor="middle">课程站点</text>
            <circle className="dot" cx="381" cy="122" r="7" />
          </g>

          {/* 2.1 站 */}
          <g className="st s21">
            <rect className="card" x="296" y="252" width="170" height="88" rx="16" />
            <text className="idx" x="316" y="282">2.1</text>
            <text className="name" x="381" y="300" textAnchor="middle">学员站</text>
            <circle className="dot" cx="381" cy="322" r="7" />
            <circle className="ring" cx="381" cy="300" r="30" />
          </g>

          {/* 2.2 站 */}
          <g className="st s22">
            <rect className="card" x="520" y="252" width="170" height="88" rx="16" />
            <text className="idx" x="540" y="282">2.2</text>
            <text className="name" x="605" y="300" textAnchor="middle">内容管线</text>
            <circle className="dot" cx="605" cy="322" r="7" />
          </g>

          {/* 未定的两支：虚线，不给编号 */}
          <path className="ghost g1" d="M690 296 L730 296 L730 190 L756 190" />
          <path className="ghost g2" d="M730 296 L730 306 L756 306" />
          <path className="ghost g3" d="M840 228 L840 264" />
          <circle className="qmark" cx="840" cy="246" r="13" />
          <text className="qglyph" x="840" y="252" textAnchor="middle">?</text>

          <g className="st win">
            <rect className="card ghostCard" x="756" y="152" width="168" height="76" rx="14" />
            <text className="name" x="840" y="197" textAnchor="middle">Windows</text>
          </g>

          <g className="st mac">
            <rect className="card ghostCard" x="756" y="264" width="168" height="76" rx="14" />
            <text className="name" x="840" y="309" textAnchor="middle">Mac</text>
          </g>

          {/* 人只在这一处过手 */}
          <path className="cursor" d="M0 0 l0 20 l5 -4 l4 8 l4 -2 l-4 -8 l6 0 z" />
        </svg>
      )}
    </div>
  )
}
