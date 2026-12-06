# CHANGELOG

## [Unreleased]

### Changed

- 站点从单文件 `index.html` 改为 Vite + React + TypeScript 工程，脚手架对齐 qtcloud-product 的 site：`App.tsx` 四屏 + 每屏一个组件与样式，SVG 进度图与发布图带窄屏紧凑版
- 版本数据不再手抄：新增 `scripts/gen-versions.mjs` 读仓内文件生成 `src/data/versions.json`，site 与 lite 共用这一份；「各端做到哪了」直接吃它
- 「产品版本」改为「站点版本」——本仓没有产品级 VERSION 文件，不拿站点版本冒充产品版本
- 发布流水线从「上传单页」改为「npm ci → lint/test → build → 上传 dist → 刷 CDN」

## [0.1.1] - 2026-12-05

单页静态站：首屏 + 现在有什么 + 内容怎么走 + 各端做到哪了 + 版本从哪出去。
