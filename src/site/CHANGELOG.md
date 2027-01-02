# CHANGELOG

本文件按 `site/*` tag 记录站点发布版本，最新版本在最上。

## [0.1.5-alpha.1] - 2027-01-02

### Changed

- 预发布环境 staging（`quanttidetech.com`）与 Release 触发：部署改 GitHub Release published 触发并按 prerelease 分流，staging 用桶 `qtcloud-course-staging-site`、域名 `course.cloud.quanttidetech.com`；新增 terraform job 只 apply `staging_site` 资源（prod count=0，为空操作）

## [0.1.4] - 2026-12-15

### Changed

- 版本管理以 `site/*` tag 为事实源：`package.json`、`package-lock.json` 与 `CHANGELOG.md` 统一对齐
- 删除历史 `site/v0.1.0-alpha.*` 标签，相关记录合并进 `0.1.2`
- 发布前校验 tag、`package.json` 与 `CHANGELOG.md` 版本一致
- 更新发布说明，tag 示例改为 `site/vX.Y.Z`

## [0.1.3] - 2026-12-10

### Changed

- 文档：产品站桶名记录改为 `qtcloud-course-site`

## [0.1.2] - 2026-12-06

### Changed

- 站点从单文件 `index.html` 改为 Vite + React + TypeScript 工程，拆为组件与样式，补组件测试与 lint
- 站点回到宣传站定位：删掉课程清单、`courses.json` 与 `gen-courses.mjs`，只留一句话、一张“一门课”结构图、一个入口
- 删“内容怎么走”与页脚，不摆平台组件与版本
- 版本数据不再写给站点，`gen-versions.mjs` 只输出学员站那份
- 发布流水线从“上传单页”改为 `npm ci` → lint/test → build → 上传 `dist` → 刷 CDN

## [0.1.1] - 2026-12-05

### Fixed

- 复用既有桶与 CDN，不再新建（`course.cloud.quanttide.com` 2026-08-23 已存在）

## [0.1.0] - 2026-12-05

### Added

- 课程云产品站上线：单页静态站，OSS 桶 + CDN（`course.cloud.quanttide.com`），推送 `site/*` tag 触发部署
