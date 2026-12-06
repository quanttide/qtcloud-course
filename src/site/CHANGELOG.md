# CHANGELOG

## [0.1.0-alpha.4] - 2026-12-06

### Changed

- 删「内容怎么走」：三节点链讲的仍是服务、桶、CLI 这些内部环节，宣传站不该出现
- 删页脚：平台组件与版本属于开发侧信息，不占宣传站的版面
- 站点只剩一句话、一张「一门课」结构图、一个入口；版本数据也不再写给站点（`gen-versions.mjs` 只输出学员站那份）

## [0.1.0-alpha.3] - 2026-12-06

### Changed

- 站点是宣传站，不列具体课程：删掉课程册点阵与 `courses.json`，改成一屏「一门课」结构示意（课程 ▸ 课时 ▸ 场景 + 验收标准），具体课程回到学员站
- 连带删掉 `scripts/gen-courses.mjs`——页面不再需要课程清单数据

## [0.1.0-alpha.2] - 2026-12-06

### Changed

- 课程云管的单元是课程：删「各端做到哪了」五组件四段进度条与「版本从哪出去」串行发布图（后者是 qtcloud-product 的叙事，本仓是五个 scope 各自 tag 各自出口），平台组件降到页脚一行
- 内容链从四段改三段，删「交付」与「救援方案」（场景实体里没有 fallback，验收标准挂在课时级），首屏说清哪三个端在读正本
- 课程册改点阵：一格一个课时，长度即课时数，空位不画；学员站有内容的课名可点（绿 + 下划线）
- 数字改由 `scripts/gen-courses.mjs` 从课程服务生成 `src/data/courses.json`，不在组件里手抄
- 首屏 lede 压到一句，页脚去掉版本号，页面宽度 60rem → 46rem
- 反思归档：`docs/dev-guide/design-reflection-2026-12-06.md`

### Fixed

- 「studio 未发布」等表述对照线上核实：课时工作台有 `studio.course.cloud.quanttide.com`，Deploy Studio 也跑过

## [0.1.0-alpha.1] - 2026-12-06

### Changed

- 站点从单文件 `index.html` 改为 Vite + React + TypeScript 工程，脚手架对齐 qtcloud-product 的 site：`App.tsx` 四屏 + 每屏一个组件与样式，SVG 进度图与发布图带窄屏紧凑版
- 版本数据不再手抄：新增 `scripts/gen-versions.mjs` 读仓内文件生成 `src/data/versions.json`，site 与 lite 共用这一份；「各端做到哪了」直接吃它
- 立产品级 `VERSION`（`0.1.0-alpha.1`）作为本仓第一个 alpha；站点的版本卡读它，不再拿站点自身版本冒充
- 发布流水线从「上传单页」改为「npm ci → lint/test → build → 上传 dist → 刷 CDN」

## [0.1.1] - 2026-12-05

单页静态站：首屏 + 现在有什么 + 内容怎么走 + 各端做到哪了 + 版本从哪出去。
