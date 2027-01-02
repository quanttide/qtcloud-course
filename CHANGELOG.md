# CHANGELOG

> 组件版本记录在各组件 CHANGELOG：`src/provider/CHANGELOG.md`、`src/lite/CHANGELOG.md`、`src/site/CHANGELOG.md`、`src/studio/CHANGELOG.md`、`src/cli/CHANGELOG.md`、`docs/CHANGELOG.md`、`tests/CHANGELOG.md`。本文件记录跨端收口与主仓版本。

## [Unreleased]

### Added

- 新增预发布环境 staging（独立域 `quanttidetech.com`、独立 state `qtcloud-course/staging.tfstate` 与五个独立桶、部署改 GitHub Release `published` 触发按 prerelease 分流、五端首次预发布上线；网关预发布域名同日接入课程云 60 条路由）
- 新增根 `ROADMAP.md` 作为本仓规划正本：取消 2026-12-27 起指向 provider plan 的规则，各 scope 与特殊文件的规划指针改回本仓 `ROADMAP.md`；记入术语与结构改名（目标 / 大纲 / 环节 / 评分细则 / 案例 / 教案）的排期
- 新增根 `TODO.md`：按 ROADMAP 分解可动手条目，写术语与结构改名的预发布版本规划（provider 0.3.1-alpha.1 至 0.4.0-rc.1、客户端 patch 线、前置与暂不做）
- 根 `ROADMAP.md` 重新梳理全局版本规划：批次一收口在途（主仓 `v0.2.0`、tests `tests/v0.2.0`、docs `docs/v0.2.1`），批次二术语与结构改名按渐进 patch 路径推进（provider 0.3.1–0.3.5，客户端逐端跟随）到 minor 收口破坏，另列后置与已知缺口
- 按特殊文件惯例整理文档：新增 `AGENTS.md`、`STATUS.md`、`docs/CONTRIBUTING.md`、`tests/CONTRIBUTING.md`；`README.md`、`CONTRIBUTING.md`、`docs/README.md`、`tests/README.md` 与五端 `README.md` 补特殊文件职责与「文档与规划」指针；规划正本统一指向 provider plan（不建本地 `ROADMAP.md` / `TODO.md`）

### Changed

- 预发布部署触发收紧为 rc（tag 含 `-rc.`）：五个 Deploy workflow 只在 rc 预发布与正式 Release 时运行，alpha/beta 预发布不再部署云上
- `provider`：课时列表顺序改为取自课程蓝图——章序在前、章内序在后摊平成一份顺序（`GET /lessons` 按课程分组、组内同序），蓝图未列出的课时排末尾、课程没有蓝图时整门按 ID。`lite` / `studio` / `cli` 不改代码即拿到与课程页一致的顺序
- `provider` / `studio`：课程新增 `online`、课时新增 `status` 上架开关，上架状态归课程云，课堂按 `Course.online=true` 与 `Lesson.status=published` 过滤

- `lite`：全面淘汰成品课件，全部课时改为按课程服务的结构化内容统一渲染；课时路由一律按课时 ID 落位，课时页底部增加上一课 / 下一课导航

### Removed

- `lite`：删除成品课件 iframe 分支、`contentHref` / `lessonSlug` 落位、静态课件同步脚本与部署搬运步骤

### Removed

- 移除本地规划文件 `ROADMAP.md`、`src/{lite,cli,studio,provider,site}/ROADMAP.md` 与 `src/{studio,provider}/TODO.md`：规划正本迁至 provider plan（root / lite / cli / studio / provider / site），未完成条目已逐条导入（含 provider `v0.3.1`、studio `v0.2.1`）

## [0.1.0] - 2026-12-15

### Added

- 文档站上线：`docs/` 按 MyST 建站，推 `docs/*` tag 触发构建并发布到 <https://docs.course.cloud.quanttide.com>（`docs/v0.1.0`）；`docs/v0.1.2` 清理冗余 CDN 域名释放配额后以精确域名上线
- `tests/v0.1.0`：初始化测试套件发布——fixtures 校验、Provider HTTP API 端到端测试、CLI 端到端测试与 Studio GUI 自动化测试，补 `tests/README.md` 与 `tests/CHANGELOG.md`
- `cli/v0.2.0`：写操作（`create` / `update` / `delete`）接入管理员令牌；命令按 `course` / `lesson` / `scene` / `criterion` 四组资源组织，`put` 改名 `update`
- `provider/v0.2.0`：写入面接入 qtcloud-auth 管理员校验、ETag 乐观并发护栏、外键与唯一性校验、OSS 读缓存 60 秒过期重拉、课时列表按 ID 升序
- `studio/v0.1.0-beta.1`：推翻重写为课程云四资源编辑台，通过 Provider API 管理 Course / Lesson / Scene / Criterion，接入管理员登录

### Changed

- `provider/v0.2.1`：CORS 放行 `Authorization` 与 `If-Match`；修复场景 PUT 字段静默丢弃、删除场景级验收标准时同步清理 `Scene.criteria` 引用
- `lite/v0.1.2`：课程清单与课时目录改从课程服务读取（`GET /courses` + `GET /courses/{id}/lessons`），不再读学员站桶静态 `/courses.json`；课程服务基址改为代码默认并支持 `QTCLOUD_COURSE_API_BASE` 覆盖；移除入仓 `.env.production`
- `lite/v0.1.1`：清单模型与课程服务客户端改用 `quanttide-course@0.1.0`，课时内容展示改用 `react-quanttide-course@0.1.0` 的 `LessonContentView`
- `site/v0.1.4`：版本管理以 `site/*` tag 为事实源，`package.json`、`package-lock.json`、`CHANGELOG.md` 统一对齐
- `studio/v0.1.0-beta.2`：构建与上传 job 增加 30 分钟超时保护
- `docs/v0.1.0`：文档迁移到 MyST 站点，补齐 API 参考、Site / Lite / Studio 页面参考与教师使用指南

### Removed

- `cli/v0.2.0`：移除 `blueprint` / `design` / `preview` 命令及 LLM 蓝图、校验与 HTML 预览模块，删除 `quanttide-agent` 依赖
- `lite/v0.1.1`：删除版本数据 `src/data/versions.json`、页脚版本链接与 `scripts/gen-versions.mjs` 生成链
- 清理过时文档与示例资料：旧 `dev-guide`、`studio/doc`、`examples/course-api`、`examples/classroom.html`、`assets/fixtures`、`assets/videos`

## [0.1.0-beta.1] - 2026-12-13

主仓 beta 版。同步发布：`provider/v0.2.0-alpha.1`、`lite/v0.1.0`、`cli/v0.1.1-alpha.2`。

### Changed

- 课程 / 课时模型对齐 toolkit `go/v0.1.0-beta.1`：课程字段为 `id` / `title` / `name` / `level` / `description`，课时按 `courseId` 归属且不再保存验收标准副本
- 产品版本改用 `pyproject.toml` 记录，删除 `VERSION`

## [0.0.5] - 2026-07-14

### Added
- 课程树四级 CRUD（Program/Course/Phase/Lesson 新建/编辑/删除）
- 发布/下架功能（Program/Course/Lesson，Course 发布检查草稿）
- JSON 导入/导出（双轨互通，file_picker）
- PreviewScreen 草稿课时提醒（MaterialBanner）
- 所有模型 `toJson` 序列化方法
- Sidebar 组件（240px 固定宽度）+ widget 测试
- ProgramService 拆分（原 CourseDataService 拆为 ProgramService + CourseDataService）
- CRUD 单元测试 × 10 + 发布测试 × 5 + 导入导出测试 × 3

### Changed
- 底部导航(NavigationBar) → 左侧导航(Sidebar)
- `_NodeType` 枚举替代字符串分发（`_rename`/`_confirmDelete`/`_togglePublish`）
- `loadLesson` 支持从内存树查找（兼容 CRUD 创建的课时）
- MainShell → MultiProvider（ProgramService + CourseDataService）
- 模型补全：Course.sortOrder, Phase.status/description

### Fixed
- 嵌套树 `List<_SpecificWidget>` 运行时协变问题（collection-for 字面量）
- `_showClassDetail(dynamic)` → `(ClassTeaching)`
- PreviewScreen CRUD 课时无法加载问题
- 补全 fixtures 占位 JSON 文件

## [0.0.2] - 2026-07-13

### Added
- 新增 studio GUI 自动化测试套件及 PreviewScreen 试听预览页，实现 Phase/Scene/Step 模型和六级编排树
- 新增 Scene 模型字段（Title/Steps/VerifyTip），完善领域模型
- 新增 Go 服务端 provider，包含 Phase 阶段模型、视频静态服务、Scene/Choice 互动课时模型
- 新增 pytest 测试框架，添加视频服务测试、视频可播放性验证及课堂视频播放自动化测试
- 新增 ROADMAP、TODO.md、CONTRIBUTING.md 等文档，明确开发路线与贡献规范

### Changed
- 重构测试文件：移动并抽离 GUI 测试工具到 tests/utils/gui.py，消除视频 URL 硬编码，测试改用 tmp_path_factory，重命名 test_server 为 test_provider
- 重构 provider：将 API 文档移至 docs/api/index.md，拆解 Course/Lesson 为独立资源
- 更新依赖锁文件 uv.lock 和 Cargo.lock
- 修订文档：审核 ROADMAP 和 TODO.md，补充 Phase 缺失，精简 v0.0.3 规划

### Fixed
- 修复版本号从 1.0.0 改为 0.0.1，对齐 CHANGELOG 和 git tag

### Removed
- 移除 Playwright 依赖及浏览器测试
- 移除冗余集成测试（由 PreviewScreen 替代）
- 移除 CHANGELOG 中由 AI 自动添加的 0.1.0 条目

## [0.0.1] - 2026-05-08

### 架构设计

- 添加课程云架构设计文档 `docs/add/index.md`，明确两个子领域划分：课程单位（Program→Course→Lesson）和教学单位（Class）
- 定义领域边界原则：课程单位定义内容，教学单位负责实施；课程域不引用组织域

### 交互设计

- 添加仪表盘页面 IXD `docs/ixd/dashboard.md`：双角色指标卡片、待办事项、快捷操作
- 添加课程研发页面 IXD `docs/ixd/course.md`：三级树形导航、内容编辑、AI 生成内容交互
- 添加教学管理页面 IXD `docs/ixd/teaching.md`：班级列表+详情面板、教学日历、开结课流程

### 数据规范

- 添加 DRD 数据需求文档 `docs/drd/`：README + program.md + class_teaching.md
- 定义 Program→Course→Lesson 三级数据 schema 和 ContentStatus 枚举
- 定义 ClassTeaching 数据 schema，含 ClassStatus/RefType 枚举
- 提取 JSON 模拟数据到 `assets/fixtures/`，通过符号链接供 studio 引用

### Studio 客户端

- 初始化 Flutter 项目 `qtcloud_course_studio`，支持 Android/iOS/Web/macOS/Linux 平台
- 添加 `provider` 状态管理和 JSON 数据加载服务
- 实现仪表盘页面：六张指标卡片（专业数、课程数、课时数、进行中班级、学员数、待处理）和两栏快捷列表
- 实现课程研发页面：Program→Course→Lesson 三级可展开树形结构，支持状态标记
- 实现教学管理页面：班级卡片列表，点击底部面板展示班级详情
- 设计 Program、Course、Lesson、ClassTeaching 四类数据模型，含 `fromJson` 工厂和 `copyWith` 方法
- 配置各平台应用显示名称为"量潮课程云"
- Linux 平台构建验证通过（`dart analyze` 零报错，`flutter build linux` 成功）

### 工具链

- 添加自动录屏脚本 `scripts/record-studio-linux.sh`（ffmpeg + xdotool）
- 首次演示录制视频 `assets/videos/studio.mp4`
