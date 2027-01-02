# Changelog

## [Unreleased]

## [0.2.1-alpha.2] - 2027-01-02

### Changed

- 预发布环境 staging（`quanttidetech.com`）与 Release 触发：部署改 GitHub Release published 触发并按 prerelease 分流，staging 用桶 `qtcloud-course-staging-studio`、域名 `studio.course.cloud.quanttidetech.com`，dart-define 的 API 基址按 staging 走 `api.quanttidetech.com`

## [0.2.1-alpha.1] - 2026-12-31

### Added

- 本地模型新增 `Goal`、`Outline`（原课程蓝图）、`LessonOutline`（原课时蓝图）、`Section`（原场景，含 `rubricIds`）、`Rubric`（原验收标准，含 `sectionId`、`points`）、`Case`（原例子版本）、`LessonPlan`（原计划）；旧类名留别名到收口
- 课程 / 课时的 `goal` 字段解析与写回（读 `goal` 回退旧 `requirement` / `intent`，写 `goal` 与旧字段并存）；课时大纲 `outline` 与旧 `blueprint` 双写

### Changed

- `CourseRepository` 与 `CourseApi` 方法换新名并走新路由，读新路由 404 时回退旧路由：`listSections` / `createSection` / `updateSection` / `deleteSection`（`/lessons/{id}/sections`、`/sections/{id}`）、`listRubrics` / `createRubric` / `updateRubric` / `deleteRubric`（`/rubrics`、`/lessons/{id}/rubrics`、`/sections/{id}/rubrics`）、`getOutline` / `saveOutline`（`/courses/{id}/outline`）、`listCases` / `getCase` / `saveCase`（`/courses/{id}/cases`）、`getPrepPreview`（`/courses/{id}/lesson-plans/preview/{case}/{lessonId}`）、`listLessonPlans` / `createLessonPlan`（`/courses/{id}/lesson-plans`）
- 界面文案换新：环节（原场景）、评分细则（原验收标准）、课程大纲 / 课时大纲（原蓝图）、案例（原例子）、教案（原计划）、备课（原组装）、备课预览（原提示词预览）
- 测试：`course_api_test.dart` 路由断言换新并补新路由 404 回退旧路由、旧字段解析断言；`studio_screen_test.dart` 断言换新

## [0.2.0] - 2026-12-23

### Added

- 接入学年字典 `GET /levels`：新增 `CourseLevel` 模型与 `CourseRepository.listLevels`（按 `sortOrder` 升序，空 key 忽略）
- 课程编辑学年下拉改由学年字典生成（`label ?? key`）；当前课程不在字典中时保留原值，空值显示「未指定学年」

### Changed

- 课程层级口径由「所属段」改为「学年」；课程详情基本信息与课程首页列表副标题按字典文案展示（`label ?? key`，空值显示「未指定学年」）
- 学年字典取不到时保留上次结果，不阻塞课程列表加载

## [0.1.1] - 2026-12-18

### Added

- 接入 Provider v0.2.3 新 API：课程与课时教学层（需求 / 意图 / 蓝图）、课程蓝图、例子版本、提示词预览与计划组装；课程详情分设「课程概览 / 教学方案」工作区
- 课程编辑增加「上架课堂」开关（`online`），课程详情展示课堂状态（已上架 / 未上架）
- 课时编辑增加「上架课堂」开关（`status`: draft / published），课时信息展示课堂状态

### Changed

- 课时工作区改为默认展示态，场景展示页与五分区场景编辑器分离；教学层随课时信息统一保存
- 界面概念收敛到已定义术语（课程 / 课时 / 场景 / 验收标准 / Provider 教学层字段），移除自造概念名
- 将课程 online 与课时 status 上架开关迁入课程云统一管理
- 场景编辑器底部操作栏适配窄窗与键盘弹起；验收标准移动归属区分归属与关联

## [0.1.1-alpha.5] - 2026-12-18

### Added

- 课程编辑增加「上架课堂」开关（`online`），课程详情展示课堂状态（已上架 / 未上架）
- 课时编辑增加「上架课堂」开关（`status`: draft / published），课时信息展示课堂状态

### Changed

- 将课程的 online 状态与课时的 status 上架开关迁入课程云统一管理

## [0.1.1-alpha.4] - 2026-12-18

### Changed

- 界面概念收敛到已定义术语：移除「课程工作室」「课程概览」「教学方案」「学习场景」「课程管理」等自造概念，改为直接使用课程、课时、场景、验收标准与 Provider 教学层字段；眉标改为 `课程 / 01`、`课时 / 01`、`场景 / 01` 等。
- 计划卡片去掉「场景核对 / 验收核对」自造指标名，改为 `场景 <n> · 验收标准 <m>`。
- 课时场景条目摘要「验收引用」改为「验收标准」。

## [0.1.1-alpha.3] - 2026-12-18

### Changed

- 课程详情建立「课程概览 / 教学方案」两个工作区：课程概览含标题区、基本信息与课时目录，教学方案含需求与意图、课程蓝图、例子版本与计划组装。
- 计划组装补充语义说明：计划是生成结果，不会改写课时、场景与验收标准；蓝图或例子修改后需重新生成。
- 验收标准移动归属对话框区分归属与关联：移动只改归属，不改标准 ID 与已有引用。
- 删除场景 / 验收标准确认写明失效位置：场景提示其他场景「学习过程」分支选项失效，验收标准提示各场景「验收关联」选项失效。
- 场景编辑器底部固定操作栏改为 `SafeArea` + `Wrap`，适配窄窗与键盘弹起，按钮不被挤出视口。

## [0.1.1-alpha.2] - 2026-12-18

第一阶段交互范式重构：从实体层级驱动的表单管理转向创作活动驱动的工作区。

### Changed

- 课时工作区（`lib/widgets/lesson_workspace.dart`）：默认展示态以学习场景为主内容，课时信息与教学层为只读辅助区（宽窗两列，窄窗纵排）；点击 `编辑课时信息` 进入独立编辑态，课时信息与教学层随 `保存课时` 统一提交，保存失败保留输入并留在编辑态。
- 场景展示页（新增 `lib/widgets/scene_view.dart`）：默认完整呈现单个场景的基本信息、学习内容、学习过程、学习支持与验收关联，提供 `返回课时` / `编辑场景` / `删除场景` 入口。
- 场景编辑器（`lib/widgets/scene_editor.dart`）：改为五个分区标签（基本信息 / 学习内容 / 学习过程 / 学习支持 / 验收关联）切换组织内容，顶部显示 `新场景` / `编辑中` / `未保存修改` 状态；分区切换保留输入、不分割保存事务；校验失败自动切到对应分区；保存成功进入场景展示页。
- 课时工作区场景条目改为 `查看` 进入场景展示页（不再直接进入编辑器），场景删除后回到课时工作区。

### Fixed

- 课时工作区不再默认展示可写输入框，遵守先展示后编辑；教学层不再需要展开即可在展示态查看与预览提示词。

## [0.1.1-alpha.1] - 2026-12-18

接入 Provider v0.2.3 新 API：教学层字段与方案组装。

### Added

- 课程与课时教学层：解析并原样回写课程需求 / 课程意图（卡片列表）、课时需求 / 课时意图与课时蓝图（场景骨架 / 验收文案 / 约束），更新实体时不再清空 Provider 已存的新字段；课程编辑表单新增需求与意图卡片编辑，课时工作区新增可展开的「教学层」编辑区。
- 方案组装接口接入（`CourseRepository` / `CourseApi`）：`GET/PUT /courses/{id}/blueprint`（课程蓝图，404 视为未设置）、`GET/PUT /courses/{id}/examples[/{version}]`（例子版本）、`GET /courses/{id}/prompt/{example}/{lessonId}`（提示词预览）、`POST/GET /courses/{id}/plans`（计划组装与取回，组装请求超时放宽到 180 秒）。
- 课程详情新增「教学方案」区：展示课程需求与意图卡片；课程蓝图按章编辑并调整章内课时顺序；例子版本按版本编辑课时标题与名物填空；计划组装按例子版本与范围（整门课 / 章 / 课时）生成并展示条数核对结果。
- 课时工作区支持按例子版本预览组装提示词（只读对话框，不调用大模型）。

## [0.1.0] - 2026-12-17

首个正式版：课程云四资源（课程 / 课时 / 场景 / 验收标准）编辑台，落地「编辑工作室 + 专业创作工作台」视觉与信息架构。

### Added

- 编辑工作室视觉系统（`lib/theme/studio_theme.dart`）：8 色设计令牌（纸白 / 内容白 / 墨黑 / 深钴蓝 / 分隔灰 / 辅助灰 / 浅蓝 / 警示红）、无阴影克制圆角主题与通用顶栏组件。
- 课程首页（`lib/widgets/course_home.dart`）：三层信息组织（顶栏 / 工作区标题区 / 编辑式课程列表区），支持轻量搜索与全局课时计数。
- 课程详情（`lib/widgets/course_detail.dart`）：先呈现课程标题区、基本信息与课时目录，再按需切换编辑课程信息表单。
- `CourseRepository.listAllLessons()`：接入 Provider `GET /lessons`，消除课程首页 N+1 请求。

### Changed

- 课时工作区（`lib/widgets/lesson_workspace.dart`）：三段式（课时信息 / 学习场景 / 验收标准），场景按序号编排为内容章节。
- 场景编辑器（`lib/widgets/scene_editor.dart`）：紧凑元信息、大面积 Markdown 编辑区、编号步骤、流程分支、并列验证/救援、标准选择器与底部固定操作栏。
- 登录页与对话框统一为暖纸白底色、纯白表面、克制边框与警示红破坏性操作按钮。
- 窄窗（< 1024px）仅在课程内折叠左侧导航为抽屉，顶栏入口改为 `打开导航`。

### Fixed

- 管理员登录遇到网关 502 / 503 / 504（认证服务冷启动唤醒）时按规范提示并自动重试（每隔 3 秒、总计最多 3 次），重试耗尽后提示稍后重试，不再直接按登录失败处理。
- 修复顶栏「刷新」清空当前选中课时的问题，刷新后保留当前课程与课时位置。
- 修复删除课程触发两次确认对话框的问题。
- 修复窄窗抽屉内点击新建课时未自动收起抽屉的问题。

## [0.1.0-rc.1] - 2026-12-17

### Fixed

- 管理员登录遇到网关 502 / 503 / 504（认证服务冷启动唤醒）时按规范提示并自动重试（每隔 3 秒、总计最多 3 次），重试耗尽后提示稍后重试，不再直接按登录失败处理。

## [0.1.0-beta.4] - 2026-12-17

### Added

- 编辑工作室视觉系统（`lib/theme/studio_theme.dart`）：落地 8 色设计令牌（纸白 / 内容白 / 墨黑 / 深钴蓝 / 分隔灰 / 辅助灰 / 浅蓝 / 警示红）、无阴影克制圆角主题与通用顶栏组件。
- 课程首页（`lib/widgets/course_home.dart`）：改为三层信息组织（顶栏 / 工作区标题区 / 编辑式课程列表区），支持轻量搜索与全局课时计数。
- 课程详情（`lib/widgets/course_detail.dart`）：先呈现课程标题区、基本信息与课时目录，再按需切换编辑课程信息表单。
- `CourseRepository.listAllLessons()`：接入 Provider `GET /lessons`，消除课程首页 N+1 请求。

### Changed

- 课时工作区（`lib/widgets/lesson_workspace.dart`）：重构为三段式（课时信息 / 学习场景 / 验收标准），场景按序号编排为内容章节。
- 场景编辑器（`lib/widgets/scene_editor.dart`）：按独立设计语言重构（紧凑元信息、大面积 Markdown 编辑区、编号步骤、流程分支、并列验证/救援、标准选择器与底部固定操作栏）。
- 登录页与对话框统一为暖纸白底色、纯白表面、克制边框与警示红破坏性操作按钮。
- 窄窗（< 1024px）仅在课程内折叠左侧导航为抽屉，顶栏入口改为 `打开导航`。

### Fixed

- 修复顶栏「刷新」清空当前选中课时的问题，刷新后保留当前课程与课时位置。
- 修复删除课程触发两次确认对话框的问题。
- 修复窄窗抽屉内点击新建课时未自动收起抽屉的问题。

## [0.1.0-beta.3] - 2026-12-16

### Added

- 左栏资源树：课程搜索（标题 / 路由短名）、课程展开折叠、课时数标注、选中态高亮
- 场景编辑改为右区工作区：五组字段（基本信息 / 学习内容 / 学习过程 / 学习支持 / 验收关联），底部固定 `取消` + `保存场景`；有未保存修改时切换场景 / 取消 / 换课时先提示（保存并继续 / 丢弃修改继续 / 留在此处），保存失败保留输入
- 场景的验收关联改复选框多选，显示 `已关联 n 项`，不再手填逗号分隔 ID
- 验收标准 `移动归属`：课时级与场景间移动，只改 `sceneId`
- 删除确认分对象写明级联影响
- 窄窗（视口 < 1024）：左栏折叠为抽屉，遮罩主区、选后自动关闭，主区顶部保留当前位置标题

### Changed

- 课时条目移到左栏课程树内（展开课程可见）；`新建课时` 仍挂在当前课程
- 删除场景对话框 `scene_dialog.dart`，由 `widgets/scene_editor.dart` 工作区取代

## [0.1.0-beta.2] - 2026-12-15

### Changed

- 发布流程：构建与上传 job 增加 30 分钟超时保护，避免慢链路上传长时间看起来卡住

## [0.1.0-beta.1] - 2026-12-15

### Added

- **推翻重写为课程云四资源编辑台**：通过 Provider API 完整管理 `Course / Lesson / Scene / Criterion`
- `CourseApi` 与 `CourseRepository`：四资源 CRUD、路径编码、Bearer token 注入、中文失败口径
- 管理员登录：qtcloud-auth `/oauth/token`，token 存 `shared_preferences`；写操作自动带 `Authorization`
- 主界面：左侧课程/课时树 + 右侧课程表单或课时工作区（课时字段、场景列表、验收标准列表）
- 场景编辑：正文、视频地址、验证方式、排序号、步骤、分支、救援方案、验收标准引用全覆盖
- 验收标准：课时级 / 场景级新建，编辑与删除；删除二次确认

### Changed

- 移除本地 Markdown 课时工作台、`lesson_md` / `lesson_store` / `directive` / `lesson_preview` 与示例课时资源
- 依赖调整：移除 `file_picker` / `flutter_markdown_plus` / `provider` / `uuid`，新增 `shared_preferences`

### Fixed

- 与 Provider 配套修正：CORS 放行 `Authorization`（否则浏览器写请求预检失败）、场景 PUT 完整持久化全部字段、删除场景级验收标准时清理场景侧引用

## [0.1.0-alpha.5] - 2026-11-21

### Changed

- 示例课时 `assets/sample-lesson.md`（AI创意第 1 课）随学员端同步：提示词按"不记清单、自然提问"重写——第 1 步一句式带读、第 2 步让 AI 替你写、第 4 步让 AI 教你写，去掉要素清单与编号式指令，tip/foot 改"不用记，开口问就行"

## [0.1.0-alpha.4] - 2026-11-21

### Changed

- 解析器改为注册表分发：新增 `lib/services/directive.dart`（`Directive` / `DirectiveRegistry` / `BlockOutcome` / `FieldOutcome`），`lesson_md.dart` 只管分节与落位；七种课时 directive 注册在 `DirectiveRegistry.lesson()`
- 自定义语法的扩展点是注册表：`parseLessonMd(md, directives: DirectiveRegistry.lesson()..register('hint', …))`，加语法不用改库
- 注：Studio 自己实现一份，**不依赖 quanttide-docs-toolkit**——两套并行演化，架构稳了再谈依赖

## [0.1.0-alpha.3] - 2026-11-21

### Changed

- 课时围栏改成 MyST directive 形状：`​```copy 标签` → `​```{copy} 标签`——与仓内 `​```{tab-set}`、`​:::{tab-item}` 同形，在 MyST 语义下是自定义 directive 而非平行方言；语义仍是课时契约的七种块，不迁就 MyST 的 admonition
- 解析器对不写花括号的围栏当场报"要写成 MyST directive 形状"，未知 directive 报 `{kind}` 名

## [0.1.0-alpha.2] - 2026-11-21

### Added

- 打开即放示例课时 `assets/sample-lesson.md`（AI创意第 1 课）：页面空着看不出这是干什么的，现在左栏是课时 Markdown、右栏是学员端形态，一眼看懂；来源栏标"示例数据"
- 存储新增 `isFileBacked`：示例与浏览器暂存保存时提示"已存到内存（不是正本）"，不假装写回正本

## [0.1.0-alpha.1] - 2026-11-21

### Fixed

- 灰屏：`dart:io` 的 `Directory.systemTemp` 在浏览器端直接抛错，App 起不来——读写层按平台拆成 `lesson_store_io.dart`（文件系统）与 `lesson_store_web.dart`（内存），编辑器与预览两边共用

### Changed

- 浏览器端可用："打开 .md 文件"装进内存编辑与预览，保存另存为下载文件；来源栏显示"浏览器内存"
- 站点标题改为"量潮课程云 Studio"（原为脚手架名 `qtcloud_course_studio`）

### Testing

- `flutter analyze` 零告警；`flutter test` 21 个全通过（含浏览器端存储）；`flutter build web` 通过并用无头 Chrome 截图确认页面渲染

## [0.0.8] - 2026-11-21

### Fixed

- 部署工作流的 Terraform 段改为只 `-target` studio 站点资源：本 root 与 provider 共用一份远端状态，0.0.7 发版时全量 apply 触发 FC 函数更新、因 ACR 镜像仓库不可达失败（站点桶 / CDN / DNS 已建成，缺的只是站点内容）

## [0.0.7] - 2026-11-21

### Added

- 课时工作台：单页两栏——左栏打开 `data/profile/<course>/lessonN-*/` 正本目录写课时 Markdown，右栏按与 qtclass-lite 相同的块模型实时预览学员端形态，保存写回正本，不留副本
- 课时 Markdown 解析 `lesson_md.dart`：`#` / `##` 分节 + 五种围栏块（note / copy / code / link / image）+ `tip` / `foot`，规则唯一；缺标题、围栏未闭合、块悬空、未知类型均当场报错
- 站点部署链路：`studio/*` tag → `.github/workflows/deploy-studio.yml`（Terraform 建站点桶 / CDN / DNS → 构建 web → 分段上传 OSS → 刷 CDN），域名 `studio.course.cloud.quanttide.com`

### Changed

- 收敛旧多屏（ProgramScreen / SceneEditorScreen / PreviewScreen、Sidebar、卡片与状态组件）与 Program / Phase / Scene / enums 模型——服务端 0.1.1-alpha.4 已删 Program 与 Phase，编辑器不再维护第二棵树；对应测试同步删除
- README 由 Flutter 脚手架样板改为工作台说明；ROADMAP / TODO 对齐本次改动

### Testing

- `flutter analyze` 零告警；`flutter test` 19 个全通过（解析器、预览、正本读写、工作台交互）；`flutter build web` 通过

## [0.1.0-legacy] - 2026-08-01

**Removed**
- 移除全部 LMS 能力（迁移至 `qtcloud-learn`，见其 ROADMAP v0.5）：
  - provider：`class.go`（domain / store / handler）与相关测试、`/classes` 路由
  - studio：assessment / class / student / teacher / submission 模型与测试、
    class / dashboard / assessment 页面与服务（data_service / assessment_service）、
    LMS assets JSON（classes / students / teachers / assessments / submissions）

**Changed**
- studio 主壳回归课程制作单一职责（仅课程研发）
- 侧边栏 ListTile 改用 Material 包裹，修复新版 Flutter 断言（flutter test 全绿）

## [0.0.6] - 2026-07-14

**Added**
- 实现 P0 API 写回功能、P1 拖拽排序及仪表盘
- ID 生成改用 UUID
- 新增 classes.json 测试夹具（含 teacherIds/studentIds）
- 完成 v0.0.6 教学管理核心功能

**Changed**
- 更新 ROADMAP 与 TODO 以反映 P0/P1 规划

**Fixed**
- 修复评审问题 #2/#5/#6/#16
- 修复 4 项评审问题

**Removed**
- 无
## [0.0.5] - 2026-07-14

### Added
- 发布/下架功能：Program、Course、Lesson 可独立发布或下架
- Course 发布时检查子级 Lesson 状态，有草稿课时则提示确认
- 草稿课时在试听页顶部显示不可见提示横幅
- 空场景课时在试听页显示引导说明

### Changed
- 重构 ProgramService 从 CourseDataService 分离，main.dart 使用 MultiProvider 管理双 Service
- _ProgramScreen 重构：CRUD 类型分发从字符串改为 _NodeType 枚举
- DashboardScreen 通过双 Service 独立读取课程和班级数据
- PreviewScreen 导入 enums.dart 以支持 ContentStatus 判断

### Fixed
- 修复 loadLesson 回退逻辑：外部数据源失败后正确降级到树内版本
- 课程树新建课时后试听页展示友好的空场景提示

---

## [0.0.4] - 2026-07-14

### Added
- 新增底部导航到侧边栏的布局迁移，实现导航结构重构。
- 新增工作流文档（workflow.md），以用户路径为骨架嵌入功能定义，并补充场景式操作步骤及 P0/P1/P2 功能需求定义。
- 新增 ROADMAP 和 TODO 分离，更新 v0.0.4 规划并清理已完成任务。

### Changed
- 重构 Sidebar 版本显示为常量引用，统一版本号动态读取机制。
- 重构 UI 组件：将卡片组件和状态标签统一至 widgets/ 目录，拆分 PreviewScreen 为子组件，改进 DataService 错误处理。
- 文档重组：精简 ROADMAP 为战略级文档，清理旧版内容；更新 TODO.md 为 v0.0.4 任务。
- 集成测试与文档：GUI 测试和联调验证移至根级 TODO 统一管理。

### Fixed
- 修复版本号更新至 0.0.4，并修正 Sidebar 版本显示方式为常量引用。

### Removed
- 移除 ROADMAP.md（已由产品级 ROADMAP 覆盖）。
## [0.0.3] - 2026-07-14

### Added
- 新增双数据源、Scene videoUrl 字段及 API 模式测试
- 实现 PreviewScreen 试听预览页
- 新增 Scene 模型 Title、Steps、VerifyTip 字段
- 添加 studio GUI 自动化测试套件及视频播放测试页面

### Changed
- 重构 GUI 测试工具，迁移至 tests/utils/gui.py 并消除视频 URL 硬编码
- 更新 TODO 文档，标记 v0.0.3 已完成项并补充 API 契约、错误状态、videoUrl 字段
- 同步 provider 和 studio ROADMAP 与产品级 ROADMAP 对齐
- 将课堂视频测试页面移至 examples/，注册 studio scope 到 contract

### Fixed
- （无显著修复项）

### Removed
- 移除 Playwright 依赖及浏览器测试
- 移除 CHANGELOG 中 AI 自动添加的 0.1.0 条目
## [0.0.2] - 2026-07-13

### 新增

- 数据模型新增 Phase、Scene、Step、Choice，Course.lessons → Course.phases，Lesson 新增 sortOrder 和 scenes
- DataService 新增 `loadLesson(String lessonId)` 按需加载课时详情
- 课程研发页 Program → Course → Phase → Lesson → Scene → Step 六级展开树
- Lesson 行末增加"试听"按钮跳转预览页
- 新建 PreviewScreen 作为试听占位页
- 集成测试覆盖应用启动和试听跳转
- 开发文档 doc/ 记录架构、数据模型和测试策略

### 测试

- 添加 Phase、Scene、Step、Choice 模型单元测试
- 更新 Program/Course/Lesson 测试适配 phases 结构
- 添加 DataService 统计逻辑单元测试
- 更新 ProgramScreen Widget 测试适配多级展开

## [0.0.1] - 2026-05-08

### 新增

- 初始化 Flutter 项目 `qtcloud_course_studio`，支持 Android/iOS/Web/macOS/Linux 平台
- 添加 `provider` 状态管理和 JSON 数据加载服务
- 实现仪表盘页面：六张指标卡片（专业数、课程数、课时数、进行中班级、学员数、待处理）和两栏快捷列表
- 实现课程研发页面：Program→Course→Lesson 三级可展开树形结构，支持状态标记
- 实现教学管理页面：班级卡片列表，点击底部面板展示班级详情
- 设计 Program、Course、Lesson、ClassTeaching 四类数据模型，含 `fromJson` 工厂和 `copyWith` 方法
- 配置各平台应用显示名称为"量潮课程云"
- Linux 平台构建验证通过（`dart analyze` 零报错，`flutter build linux` 成功）

### 修复

- ClassScreen 尾部 Column 溢出

### 重构

- JSON 测试数据抽取到 `assets/fixtures/`，通过符号链接供 studio 引用

### 测试

- 添加 Program、Course、Lesson 模型单元测试
- 添加 ClassTeaching 模型单元测试
- 添加 ContentStatus、ClassStatus 枚举测试
- 添加 DashboardScreen、ProgramScreen、ClassScreen Widget 测试
- 添加应用启动 Widget 测试
