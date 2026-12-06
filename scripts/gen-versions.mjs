// 跨 scope 的版本事实：只在这里读仓内文件，site 与 lite 都吃这一份输出。
// 阶段（stage）不按版本号推，是人的判断，依据写在 STAGE_NOTE 里。
import fs from 'node:fs'
import path from 'node:path'

const SRC = path.resolve(import.meta.dirname, '..')
const OUTS = [
  path.join(SRC, 'src/site/src/data/versions.json'),
  path.join(SRC, 'src/lite/src/data/versions.json'),
]

const STAGE_NOTE = {
  site: '4 上线 · 有线上地址 course.cloud.quanttide.com',
  lite: '4 上线 · 有线上地址 lite.course.cloud.quanttide.com',
  provider: '4 上线 · 函数计算在跑，课程 API 挂在 api.quanttide.com/qtcloud-course',
  cli: '4 上线 · crates.io 有包，tag 逐版本发',
  studio: '3 验收 · Flutter 界面代码在，未发布',
}

const read = (p) => fs.readFileSync(p, 'utf8')
const grab = (file, re) => {
  const m = read(file).match(re)
  if (!m) throw new Error(`读不到版本号：${file}`)
  return m[1]
}

// home：这个组件的线上入口。站点页脚直接渲染它，不在页面里手抄地址。
const parts = [
  { name: '课程站点', scope: 'site', home: 'https://course.cloud.quanttide.com/' , ver: grab(path.join(SRC, 'src/site/package.json'), /"version":\s*"([^"]+)"/), stage: 4 },
  { name: '学员站', scope: 'lite', home: 'https://lite.course.cloud.quanttide.com/', ver: grab(path.join(SRC, 'src/lite/package.json'), /"version":\s*"([^"]+)"/), stage: 4 },
  { name: '内容服务', scope: 'provider', home: 'https://api.quanttide.com/qtcloud-course', ver: grab(path.join(SRC, 'src/provider/CHANGELOG.md'), /##\s*\[?([0-9]+\.[0-9]+\.[0-9]+(?:-[a-z]+\.[0-9]+)?)/), stage: 4 },
  { name: '内容管线', scope: 'cli', home: 'https://crates.io/crates/qtcloud-course-cli', ver: grab(path.join(SRC, 'src/cli/Cargo.toml'), /^version\s*=\s*"([^"]+)"/m), stage: 4 },
  { name: '课时工作台', scope: 'studio', home: 'https://studio.course.cloud.quanttide.com/', ver: grab(path.join(SRC, 'src/studio/pubspec.yaml'), /^version:\s*(\S+)/m), stage: 3 },
]

// 产品版本：仓里没有 VERSION 文件时，取站点自己的版本当作整体版本
const productFile = path.join(SRC, 'VERSION')
const product = fs.existsSync(productFile)
  ? read(productFile).trim()
  : grab(path.join(SRC, 'src/site/package.json'), /"version":\s*"([^"]+)"/)

const payload = { generatedAt: new Date().toISOString(), product, parts, stageNote: STAGE_NOTE }
for (const out of OUTS) {
  fs.mkdirSync(path.dirname(out), { recursive: true })
  fs.writeFileSync(out, JSON.stringify(payload, null, 2) + '\n', 'utf8')
}
console.log(`versions.json → ${OUTS.length} 处：${parts.length} 个组件`)
