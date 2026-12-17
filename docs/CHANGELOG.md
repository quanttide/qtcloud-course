# CHANGELOG

所有显著变更都将记录在此文件中。

格式基于 [Keep a Changelog](https://keepachangelog.com/zh-CN/1.0.0/)。

## [Unreleased]

### Added

- 新增 Studio 视觉重构方案（`dev-guide/studio.md`）：明确「编辑工作室 + 专业创作工作台」视觉方向、四个核心页面定义、基础色彩令牌、保持不变的业务边界与推进顺序；`myst.yml` 目录与文档站首页链接同步。
- Provider 课时与验收标准接口说明补删除级联（课程删连带课时、场景、验收标准；课时删连带场景、验收标准；失败整体回滚）与验收标准移动归属（只改 `sceneId`，不兼容目标回 400）。
- Provider API 参考新增课程蓝图（Blueprint）、例子（Example）与计划组装（Plan）接口：契约按课程域规格 alpha.4 归位，组装机制已在实验室 provider 验证——课时需求与意图进提示词作判断依据、不写进输出，条数守恒（`checks` 随响应返回），槽位标注不残留，内存缓存，密钥未配置回 502。
- 命令行参考补充 `course` 与 `lesson` 的三级命令：课程蓝图 / 例子 / 计划 / 提示词预览，以及课时需求 / 意图 / 蓝图的字段读写。

### Changed

- 分离 Studio 设计与开发信息：将设计令牌、组件视觉规范、骨架与尺寸、ASCII 设计图、页面连续性、设计原则与推进顺序迁入 `dev-guide/studio.md`（Studio 视觉设计规范）；`api-references/studio.md` 保留页面参考与开发契约（开发规格书），两份文档交叉互引。
- Studio 页面参考与规格书进入视觉设计深化阶段（`api-references/studio.md`）：规则状态管理升级为三态（`现行` / `待验收` / `待改`），将已落地但未做视觉走查的规则标为 `待验收`；新增「组件视觉规范（待改）」（排版字号阶梯、输入框与展示文本区分、按钮尺寸与 8 个核心组件结构）与「课程详情与课时工作区连续性（待改）」，同步更新课时工作区 ASCII 图。
- Studio 页面参考与规格书按新视觉重构方案（`dev-guide/studio.md`）重写：改为课程首页三层信息组织、课程详情标题区与课时目录、课时工作区三段式、场景编辑器独立设计语言与 8 色设计令牌；未落地界面规则标为 `待改`，保留的业务与接口语义标为 `现行`。
- Studio 页面参考与规格书同步 beta.3 界面：场景编辑改右区工作区（五组字段、保存语义、验收关联多选）、验收标准移动归属、左栏资源树搜索/折叠/课时数、删除确认分对象影响、窄窗 1024 视口抽屉；规格书首批 `待改` 规则转为 `现行`。
- Provider API 参考按资源拆分为 `provider/index`（总览与通用约定）、`provider/courses`（课程实体、蓝图与计划组装）、`provider/lessons`（课时、场景与验收标准）三篇；`myst.yml` 目录与文档站首页链接同步。

## [0.1.3] - 2026-12-16

### Changed

- Lite 页面参考与教师使用指南同步淘汰成品课件：全部课时按课程服务结构化内容渲染，补充课时页上一课 / 下一课导航与课时 ID 路由说明。

## [0.1.2] - 2026-12-15

### Fixed

- 清理冗余的 CDN 域名释放配额后，文档站以 `docs.course.cloud.quanttide.com` 上线。

## [0.1.0] - 2026-12-15

### Added

- 文档站首次上线：Provider API 参考、命令行参考、Site / Lite / Studio 页面参考与 Lite / Studio 教师使用指南。
- `myst.yml` 配置站点目录，`deploy-docs.yml` 发布到 `docs.course.cloud.quanttide.com`。
