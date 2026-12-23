# CHANGELOG

## [Unreleased]

## [0.3.0] - 2026-12-23

### Added

- 新增 `level` 学年字典资源组：`level list` / `get` / `create` / `update` / `delete` 对接 provider `/levels`（写入需管理员令牌）
- `Resource::Level` 与学年字典路径 `/levels`（id 即 key）；补 Rust 单元测试、CLI 参数测试与端到端测试

### Changed

- README 与帮助文案补学年字典说明；课程 `level` 口径同步学年（`/levels` 初始 大一 → 研二）
- 集成测试夹具课程 `level` 改为学年

## [0.2.1-alpha.2] - 2026-12-16

### Fixed

- `course list` / `lesson list` 直接输出服务端原始 JSON，不再因标准库旧类型反序列化丢弃 `requirement` / `intent` / `blueprint` 教学层字段

## [0.2.1-alpha.1] - 2026-12-16

### Added

- `course` 增加三级命令配套 provider v0.2.3-alpha.1：`course blueprint get/update`（课程蓝图）、`course example list/get/update`（例子版本）、`course plan list/create`（计划组装与取回）、`course prompt get`（提示词预览）
- `lesson` 增加三级命令：`lesson requirement` / `lesson intent` / `lesson blueprint` 各提供 `get` / `update`，直接读写课时实体上的教学层字段（`update` 先取整条课时、替换字段后整体 PUT）


## [0.2.0] - 2026-12-15

### Added

- 写操作（`create` / `update` / `delete`）带 `Authorization: Bearer <令牌>`：按 `--auth` / `QTCLOUD_COURSE_AUTH_URL` 从身份云共享凭据文件（`~/.config/quanttide/credentials.json`，`QTCLOUD_CREDENTIALS` 可改）取令牌，取不到直接报错，不静默降级

### Changed

- 命令去掉 `api` 分组，按资源分为 `course` / `lesson` / `scene` / `criterion` 四组，每组提供 `list` / `get` / `create` / `update` / `delete`（原 `put` 改名 `update`）；资源名固定单数，不再接受 `courses` / `lessons` / `scenes` / `criteria` 别名
- 移除 `blueprint` / `design` / `preview` 命令及 LLM 蓝图、校验与 HTML 预览模块，删除 `quanttide-agent` 依赖

## [0.2.0-alpha.1] - 2026-12-15

### Changed

- 命令去掉 `api` 分组，按资源分为 `course` / `lesson` / `scene` / `criterion` 四组，每组提供 `list` / `get` / `create` / `update` / `delete`（原 `put` 改名 `update`）；资源名固定单数，不再接受 `courses` / `lessons` / `scenes` / `criteria` 别名
- 移除 `blueprint` / `design` / `preview` 命令及 LLM 蓝图、校验与 HTML 预览模块，删除 `quanttide-agent` 依赖

## [0.1.1] - 2026-12-15

### Added
- 引入 quanttide-course 相关模型与路由路径

### Changed
- 将 quanttide-course 依赖升级至 0.1.0
- 统一课程研发文档口径，清除其中的直角引号

## [0.1.1-alpha.2] - 2026-12-13

### Changed

- 跟上 `provider 0.2.0-alpha.1`：课程字段改名后（`title` / `name` / `level`）、课时不再嵌在课程里，`api lessons` 仍按 `/courses/{id}/lessons` 取；代码注释里"按 sortOrder 排序"的说法改成按 ID 排。

## [0.1.1-alpha.1] - 2026-12-06

### Changed

- 版本越到 `0.1.0` 之上：crates.io 上 7 月发的 `0.1.0` 正式版压着 beta 序列，`cargo install qtcloud-course-cli` 装的是那个老版本；补丁位抬到 1 才盖得住
- 包描述改为当前职责（读写课程服务），原文写的是"从 Markdown 生成课程蓝图"，那个能力早就不在 cli 里

## [0.1.0-beta.4] - 2026-12-05

### Added

- `api` 子命令组：接入课程服务（provider）——`courses` / `lessons <course>` / `scenes <lesson>` / `criteria <lesson>` 读、`get` / `put` / `delete <resource> <id>` 单实体读写删；`put` 以服务端保存后的实体为准打印，更新是否生效不用二次确认
- 资源类型统一为当前模型：`course` / `lesson` / `scene` / `criterion`（旧 Program/Phase 已从服务端裁掉）

### Changed

- `ProviderClient` 按当前 API 重写：路径去掉 `/v1` 与 `/programs`，改为 `/courses`、`/lessons/{id}/scenes`、`/lessons/{id}/criteria` 等资源根路径；404 单独提示
- README 的 `import` / `export` 段替换为 `api` 用法（那两个命令代码里早已不存在）
- 顺手修既有 lint 债：`cargo fmt` 全量与 clippy `-D warnings` 双绿（未用 import、可省略生命周期、`map_or` → `is_some_and`）


## [0.1.0] - 2026-07-17

### Added

- `course blueprint` / `design` / `preview` — 课程蓝图（Program → Course → Phase → Lesson）
- `lesson blueprint` / `design` / `preview` — 课时蓝图（Lesson → Scene，两遍 LLM）
- `scene blueprint` / `design` / `preview` — 场景蓝图（Scene → Steps）
- 从 Markdown 原始资料生成结构化 JSON 蓝图
- `design` 子命令：基于已有 JSON + 人类指示迭代修改
- `preview` 子命令：JSON → HTML 渲染，支持 `--template` 自定义模板
- 两遍 LLM 调用：先切场景（提取），再编排（排序 + 挂异常分支）
- Program → Course → Phase → Lesson → Scene → Step 六级数据层级
- 场景类型为操作步骤，异常通过嵌套 `exception` 字段表达
- JSON 校验：`validate_course_json` / `validate_lesson_json` / `validate_scene_json`
- `qtcloud-devops` 集成：`release publish` 发布工作流
- CI：build-cli（三平台构建）+ publish-cli（crates.io 发布）
- 配置：`LLM_API_KEY` / `LLM_MODEL` / `LLM_BASE_URL` 环境变量
- 40 个测试，45.68% 代码覆盖率

## [0.1.0-beta.3] - 2026-07-17

### Fixed

### Fixed
- lesson preview: 所有场景均作为主场景渲染，exception 嵌套在父场景下
- lesson preview: truncate() 处理多字节 UTF-8 字符边界 panic
- HTML 改为基于场景文件渲染，不再依赖课时蓝图的场景拆分
- CI workflows: actions/checkout 和 upload-artifact 版本修正


## [0.1.0-beta.1] - 2026-07-17

### Added
- `lesson blueprint` 两遍 LLM 调用（切场景 → 编排）
- `lesson design` 子命令
- `scene blueprint` 和 `scene design` 子命令
- `course preview` / `lesson preview` / `scene preview` 命令（JSON→HTML）
- preview `--template` 参数：支持自定义 HTML 模板
- CI workflows：build-cli / publish-cli

### Changed
- 场景类型改为操作步骤（step），异常通过嵌套 exception 字段表达
- `course blueprint` 输出不再含 Scene 层级
- 移除所有 `duration_minutes`（时长是录制实测值，非设计数据）
- CHANGELOG 按 Keep a Changelog 规范重排
- docs 拆分为 course/lesson/scene 三份独立文档

## [0.1.0-alpha.6] - 2026-07-16

### Added
- `course design` 子命令：基于已有课程蓝图 + 人类指示迭代修改
- `lesson blueprint` 子命令：从 Markdown 生成课时 Scene 级设计
- `lesson design` 子命令：基于已有课时蓝图 + 人类指示迭代修改
- `LessonBlueprint` 类型：含 scenes 的完整课时结构
- `validate_lesson_json`：课时蓝图 JSON 校验

### Changed
- `course blueprint` 输出改为 Program → Course → Phase → Lesson 四级结构（不含 Scene）
- `types.rs`：分离 `CourseBlueprint`（无 scenes）和 `LessonBlueprint`（含 scenes）
- `course::run` 拆分为 `run_blueprint` 和 `run_design`
- `lesson` 模块：新增 `run_blueprint` 和 `run_design`

## [0.1.0-alpha.5] - 2026-07-16

### Changed
- 命令简化为 `course blueprint --from <md> --to <json>`
- 移除 topic 位置参数，主题从文件名推断
- 移除 `--format` 标记，始终输出结构化 JSON
- 移除 `--output-path`，改为 `--to` 必选参数
- 移除 `--input-path`，改为 `--from` 必选参数
- 移除 validate/import/export 子命令
- 提示词优化：区分教学目标和工具演示

### Added
- `course --format`：输出结构化 JSON，兼容 Studio 导入格式
- `validate` 子命令：校验课程 JSON 数据结构完整性
- `import` 子命令：从蓝图 JSON 导入课程结构到 Provider API
- `export` 子命令：从 Provider API 导出课程数据为 JSON
- 提示词优化：输出 Program → Course → Phase → Lesson → Scene 五层结构
- 环境配置统一：`QTCLOUD_API_BASE_URL`（默认 `http://localhost:8080`）
- 单元测试：5 个测试覆盖 validate/json format/prompt
- Mock 注入：`course::run` 接受 `Option<&LLM>`，测试通过 `MockHttpClient` 注入

## [0.1.0-alpha.3] - 2026-07-04

### Added
- `src/lib.rs`，暴露 `blueprint` 模块作为库接口

## [0.1.0-alpha.2] - 2026-07-04

### Added
- `--input-path` 参数：提供原始资料作为上下文
- `--output-path` 参数：直接写入文件

## [0.1.0-alpha.1] - 2026-07-04

### Added
- 无状态 CLI，支持 `blueprint` 子命令
- 通过 `quanttide-agent` 调用 DeepSeek 生成课程蓝图
