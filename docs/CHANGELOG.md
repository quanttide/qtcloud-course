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

- Studio 视觉与信息架构重构落地（`src/studio`）：实现 8 色编辑工作室设计令牌、课程首页三层信息组织、课程详情标题区与课时目录、三段式课时工作区、独立设计语言场景编辑器、统一登录页与对话框；`api-references/studio.md` 规格书全部 `待改` 规则转为 `现行`，同步更新 `user-guide/studio.md` 与 `src/studio/README.md`。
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
