# CHANGELOG

所有显著变更都将记录在此文件中。

格式基于 [Keep a Changelog](https://keepachangelog.com/zh-CN/1.0.0/)。

## [Unreleased]

### Changed

- `dev-guide/index.md` 的领域模型一条改为「单一事实源在 provider 自己的 `internal/domain`，不再复用外部 toolkit 的 Go 类型」
- 文档站只留读者要读的内容：删除 `docs/dev-guide/domain.md`（领域模型、研发循环、端位与边界、术语改名前案）并从站点目录注销，这些工程认识改由软件工程档案承载；其余页对它的入链已改指 API 参考
- `docs/dev-guide/index.md` 只留端位分工、仓库结构与本地验证；`docs/dev-guide/ui/lite.md` 与 `site.md` 删除本地运行与构建发布节（含内部路径、本地端口与发布链）
- `docs/api-references/provider/` 去掉实现细节（路由装配与内部路径、ETag 背后的摘要算法、存储后端开关、上模型接口与密钥变量、实验室验证路径与内存缓存），只留接口契约

### Added

- 新增 `docs/dev-guide/domain.md` 的「术语与结构（待改 · 未落地）」节，记录术语与结构改名定案（课程目标 / 课程大纲 / 课时目标 / 课时大纲 / 环节 / 评分细则 / 案例 / 教案、英文名与连带改动面）；排期见根 `ROADMAP.md`。

## [0.2.1-alpha.1] - 2027-01-02

### Changed

- 预发布环境 staging（`quanttidetech.com`）与 Release 触发：部署改 GitHub Release published 触发并按 prerelease 分流，staging 用桶 `qtcloud-course-staging-docs`、域名 `docs.course.cloud.quanttidetech.com`、状态 `qtcloud-course/staging.tfstate`

## [0.2.0] - 2026-12-30

### Added

- 新增产品介绍 `docs/intro/index.md`（课程云为何存在、围着什么转、对外交付什么、与其它云的边界），并在 `docs/myst.yml` 站点目录与 `docs/README.md` 分区索引登记为四个分区之一。
- 新增 `docs/CONTRIBUTING.md`（文档维护规则：分区读者边界、事实单点、文档站发布闸门）；`docs/README.md` 补「这个 scope 的特殊文件」小节，现状指向根 `STATUS.md`，规划指向 provider plan（本地不设 `ROADMAP.md` / `TODO.md`）。
- 新增 Studio 视觉重构方案（`dev-guide/studio.md`）：明确「编辑工作室 + 专业创作工作台」视觉方向、四个核心页面定义、基础色彩令牌、保持不变的业务边界与推进顺序；`myst.yml` 目录与文档站首页链接同步。
- Provider 课时与验收标准接口说明补删除级联（课程删连带课时、场景、验收标准；课时删连带场景、验收标准；失败整体回滚）与验收标准移动归属（只改 `sceneId`，不兼容目标回 400）。
- Provider API 参考新增课程蓝图（Blueprint）、例子（Example）与计划组装（Plan）接口：契约按课程域规格 alpha.4 归位，组装机制已在实验室 provider 验证——课时需求与意图进提示词作判断依据、不写进输出，条数守恒（`checks` 随响应返回），槽位标注不残留，内存缓存，密钥未配置回 502。
- 命令行参考补充 `course` 与 `lesson` 的三级命令：课程蓝图 / 例子 / 计划 / 提示词预览，以及课时需求 / 意图 / 蓝图的字段读写。
- Provider API 参考写明课时列表顺序取自课程蓝图（章序 → 章内序摊平），蓝图是课时顺序的唯一正本、`stages` 不承担顺序；调序就是改蓝图（`PUT /courses/{courseId}/blueprint`），蓝图未列出的课时排末尾。

### Changed

- 按已拍板的四分区边界重切文档：新增用户指南入口 `user-guide/index.md`、宣传站 `user-guide/site.md`，新增开发指南 `dev-guide/index.md`、`dev-guide/domain.md`（领域模型与研发循环）与 `dev-guide/ui/` 界面行为契约族（`ui/index.md`、`ui/lite.md`、`ui/site.md`、`ui/studio/` 九篇）；`user-guide/studio.md` 改写为按角色与动作线的操作稿，`user-guide/lite.md` 合并课站操作并按教师 / 学员与访客分节。原 `api-references/studio/`、`api-references/lite.md`、`api-references/site.md` 的页面参考迁出 API 参考，内容全部落到 `dev-guide/ui/`（契约）与 `user-guide/`（操作）；同步更新 `myst.yml` 目录、`docs/README.md`、`docs/CONTRIBUTING.md` 与相关链接。
- Studio 页面参考、教师使用指南与视觉设计规范收敛界面概念：只使用课程、课时、场景、验收标准与 Provider 教学层字段，移除课程工作室、课程概览、教学方案、学习场景、课程管理、场景核对 / 验收核对这些自造概念。
- Studio 教师使用指南与视觉设计规范同步评审收敛：课程详情明确「课程概览 / 教学方案」两个工作区；验收标准区分归属与关联，移动归属不改已有引用；计划明确为生成结果、不改写实际内容，蓝图或例子修改后需重新生成；删除确认文案写明失效位置。
- Studio 页面参考、视觉设计规范与教师使用指南同步第一阶段交互范式重构（v0.1.1-alpha.2）：课时工作区展示态 / 编辑态、场景展示页、分区场景编辑器与单一保存事务；新增 `交互范式规则（待验收）`，信息架构与保存语义同步更新。

- Studio 页面参考与教师使用指南接入 Provider v0.2.3 教学方案：补课程需求 / 意图卡片、课时教学层、课程蓝图按章编排、例子版本、计划组装与提示词预览的界面行为与操作说明。

- 分离 Studio 设计与开发信息：将设计令牌、组件视觉规范、骨架与尺寸、ASCII 设计图、页面连续性、设计原则与推进顺序迁入 `dev-guide/studio.md`（Studio 视觉设计规范）；`api-references/studio.md` 保留页面参考与开发契约（开发规格书），两份文档交叉互引。
- Studio 页面参考与规格书进入视觉设计深化阶段（`api-references/studio.md`）：规则状态管理升级为三态（`现行` / `待验收` / `待改`），将已落地但未做视觉走查的规则标为 `待验收`；新增「组件视觉规范（待改）」（排版字号阶梯、输入框与展示文本区分、按钮尺寸与 8 个核心组件结构）与「课程详情与课时工作区连续性（待改）」，同步更新课时工作区 ASCII 图。
- Studio 页面参考与规格书按新视觉重构方案（`dev-guide/studio.md`）重写：改为课程首页三层信息组织、课程详情标题区与课时目录、课时工作区三段式、场景编辑器独立设计语言与 8 色设计令牌；未落地界面规则标为 `待改`，保留的业务与接口语义标为 `现行`。
- Studio 页面参考与规格书同步 beta.3 界面：场景编辑改右区工作区（五组字段、保存语义、验收关联多选）、验收标准移动归属、左栏资源树搜索/折叠/课时数、删除确认分对象影响、窄窗 1024 视口抽屉；规格书首批 `待改` 规则转为 `现行`。
- Provider API 参考按资源拆分为 `provider/index`（总览与通用约定）、`provider/courses`（课程实体、蓝图与计划组装）、`provider/lessons`（课时、场景与验收标准）三篇；`myst.yml` 目录与文档站首页链接同步。
- Studio 页面参考按页面拆分为 `studio/index`（总览、整体布局与删除确认）、`studio/course-home`（课程首页）、`studio/course-detail`（课程详情）、`studio/lesson`（课时操作）、`studio/scene-view`（场景展示页）、`studio/scene-editor`（场景编辑器）、`studio/criterion`（验收标准操作）、`studio/teaching-plan`（教学层与计划组装）与 `studio/login`（登录）九篇；`myst.yml` 目录、文档站首页与测试文档引用同步。

### Removed

- 原 `api-references/studio/`、`api-references/lite.md`、`api-references/site.md` 的页面参考已从 API 参考分区迁出，分别落到 `dev-guide/ui/`（界面行为契约）与 `user-guide/`（按角色的操作线）。

> 发布：tag `docs/v0.2.0`（2026-12-30），Deploy Docs run `52761113896` success；线上回读 `/`、`/intro/`、`/user-guide/`（含 `/user-guide/studio/`、`/user-guide/lite/`、`/user-guide/site/`）、`/dev-guide/`、`/dev-guide/domain/`、`/dev-guide/ui/`、`/dev-guide/ui/studio/`、`/dev-guide/studio/`、`/api-references/provider/`、`/api-references/cli/` 均 200，`/intro/` 命中「课程研发的基座」「事例」、`/dev-guide/domain/` 命中「领域模型」「研发循环」；旧路径 `/api-references/studio/`、`/api-references/lite/`、`/api-references/site/` 仍 200（旧页残留，未随新站清除）（2026-12-30）。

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
