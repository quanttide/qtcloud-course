// 课程册：从课程服务取每门课的课时、场景、正文数，写到 src/data/courses.json。
// 课程云管的单元是课程，站点首页列的就是这份数据——不在组件里手抄。
//
// 取不到服务时保留仓里已有的 courses.json（不阻断构建），并在 generatedAt 里看得出是哪天的数。
import fs from 'node:fs'
import path from 'node:path'

const SRC = path.resolve(import.meta.dirname, '..')
const OUT = path.join(SRC, 'src/site/src/data/courses.json')
const BASE = process.env.QTCLOUD_COURSE_API || 'https://api.quanttide.com/qtcloud-course'

const get = async (p) => {
  const res = await fetch(`${BASE}${p}`, { signal: AbortSignal.timeout(20000) })
  if (!res.ok) throw new Error(`${p} → ${res.status}`)
  return res.json()
}

// 学员站（lite）的课程清单：slug 是它的路由段，每门课挂了多少课时也要数出来。
// 学员站的课时不全来自课程服务——成品课件走 iframe，服务里没有对应实体，
// 所以这两个数字会不一样，课程册必须分开写，不能拿服务的 0 课时当「这门课是空的」。
const liteCatalog = () => {
  const file = path.join(SRC, 'src/lite/src/courses.ts')
  const catalog = new Map()
  let src
  try {
    src = fs.readFileSync(file, 'utf8')
  } catch {
    return catalog
  }
  // 以 slug 为界切块，块内数 material 条目
  const blocks = src.split(/slug:\s*'/).slice(1)
  for (const b of blocks) {
    const slug = b.slice(0, b.indexOf("'"))
    const body = b.slice(b.indexOf("'") + 1, b.indexOf("\n  },") + 1)
    const lessons = [...body.matchAll(/material:\s*'/g)].length
    catalog.set(slug, lessons)
  }
  return catalog
}

const main = async () => {
  const lite = liteCatalog()
  const courses = await get('/courses')
  const out = []
  for (const c of courses) {
    const lessons = await get(`/courses/${c.id}/lessons`)
    let scenes = 0
    let written = 0
    for (const l of lessons) {
      const ss = await get(`/lessons/${l.id}/scenes`)
      scenes += ss.length
      written += ss.filter((s) => (s.body || '').trim().length > 0).length
    }
    out.push({
      id: c.id,
      name: c.name,
      lessons: lessons.length,
      scenes,
      written,
      /** 学员站挂了几课时（0 = 没上站；含成品课件，可能多于服务里的课时数） */
      liteLessons: lite.get(c.id) ?? 0,
    })
  }
  // 再走一遍课时，数「有正文的课时」——顺序无关，单独一轮更直白
  for (const c of out) {
    const lessons = await get(`/courses/${c.id}/lessons`)
    for (const l of lessons) {
      const ss = await get(`/lessons/${l.id}/scenes`)
      if (ss.some((s) => (s.body || '').trim().length > 0)) c.lessonsWithBody += 1
    }
  }
  out.sort((a, b) => b.lessons - a.lessons || a.name.localeCompare(b.name, 'zh'))
  const payload = {
    generatedAt: new Date().toISOString().slice(0, 10),
    source: BASE,
    courses: out,
  }
  fs.mkdirSync(path.dirname(OUT), { recursive: true })
  fs.writeFileSync(OUT, JSON.stringify(payload, null, 2) + '\n', 'utf8')
  const sum = out.reduce((n, c) => n + c.lessons, 0)
  console.log(`courses.json → ${out.length} 门课 / ${sum} 课时`)
}

main().catch((err) => {
  console.warn(`取课程服务失败：${err.message}——保留仓里已有的 courses.json`)
  process.exit(0)
})
