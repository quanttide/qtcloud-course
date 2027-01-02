# CHANGELOG

## [Unreleased]

## [0.3.1-alpha.7] - 2027-01-02

### Changed

- 预发布环境 staging（`quanttidetech.com`）与 Release 触发：部署改 GitHub Release published 触发并按 prerelease 分流，staging 用状态 `qtcloud-course/staging.tfstate`、数据桶 `qtcloud-course-staging-data`、FC `qtcloud-course-staging`
- provider 的 plan/apply 收敛到四个 provider 资源（RAM 角色、角色策略、FC 函数、HTTP 触发器），并加读回（网关 `/qtcloud-course/health`，staging 失败回退 FC 直连 `/healthz`）；`version.go` 随下一个 tag 升版

## [0.3.1-alpha.6] - 2026-12-31

### Added

- 备课预览别名 `GET /courses/{courseId}/lesson-plans/preview/{case}/{lessonId}`，与 `/prompt/{example}/{lessonId}` 同存储、同响应（路径参数 `case` 即案例版本名）

### Changed

- 旧名路由响应加 `Deprecation: true` 响应头（旧字段 / 旧路由行为不变、不删，收口版连同旧名一起删）：`/blueprint`、`/scenes`（含 `/lessons/{id}/scenes`）、`/criteria`（含 `/lessons/{id}/criteria`、`/scenes/{id}/criteria`）、`/examples`、`/plans`、`/prompt/{example}/{lessonId}`；对应新名路由不加该头
- 旧字段注释补齐收口说明：`Scene.Criteria`（`criteria`，新名 `rubricIds`）等
- 单测：`plan_test.go`、`handler_test.go` 补旧名路由 200 且带 `Deprecation` 头、新名路由不带、备课预览别名与 `/prompt` 响应相等断言

## [0.3.1-alpha.5] - 2026-12-31

### Added

- 案例 `Case` / `CaseLesson`（原 `Example` / `ExampleLesson` 新名；旧名留别名并存到收口）、教案 `LessonPlan` / `LessonPlanLesson`（原 `Plan` / `PlanLesson` 新名；旧名留别名并存到收口）
- 案例路由 `GET /courses/{courseId}/cases`、`GET / PUT /courses/{courseId}/cases/{version}`，与 `/examples` 同 `ExampleStore` 同存储（表 `ex` 复用）
- 教案路由 `GET / POST /courses/{courseId}/lesson-plans`，与 `/plans` 同 `PlanStore` 同存储（表 `plan` 复用）

### Changed

- 组装产物类型改指 `LessonPlanLesson` / `LessonPlan`（与旧别名同形，条数守恒 `checks` 沿用）；教案请求体与响应字段不变（`example` / `scope`）
- 单测：`plan_test.go` 补案例 / 教案新旧路由同存储等价与条数守恒断言

## [0.3.1-alpha.4] - 2026-12-31

### Added

- 评分细则 `Rubric`（原 `Criterion` 新名；`Rubric = Criterion` 别名并存到收口）；`Criterion.Points`（`json:"points,omitempty"`，缺省保留、不强制）
- 环节侧评分细则引用 `Scene.RubricIDs`（`json:"rubricIds,omitempty"`）
- 评分细则路由 `GET /rubrics`、`GET / PUT / DELETE /rubrics/{id}`、`GET / POST /lessons/{lessonId}/rubrics`、`GET / POST /sections/{sectionId}/rubrics`，与 `/criteria` 路由同 `CriterionStore` 同存储（表 `cri` 复用）

### Changed

- `rubricIds` ↔ `criteria` 双读双写（`NormalizeScene`，只补缺的一侧、不改写已给的字段）；环节级评分细则创建 / 删除时两端引用一起回填 / 清掉
- 归属规则不变：课时级（无 `sceneId` / `sectionId`）为总评，环节级为分项；移动归属只改 `sceneId` / `sectionId`
- 单测与集成：`domain_test.go`、`criterion_test.go` 补评分细则 CRUD、`points` 可空与有值、归属移动、级联删除断言

## [0.3.1-alpha.3] - 2026-12-31

### Added

- 环节 `Section`（原 `Scene` 新名；`Section = Scene` 别名并存到收口）；`Criterion.SectionID`（`json:"sectionId,omitempty"`）与 `Choice.TargetSectionID`（`json:"targetSectionId,omitempty"`）
- 环节路由 `GET / POST /lessons/{lessonId}/sections`、`GET / PUT / DELETE /sections/{id}`，与 `/scenes` 路由同 `SceneStore` 同存储

### Changed

- 验收标准归属与分支选项双读双写（`NormalizeCriterion`、`NormalizeScene`，只补缺的一侧、不改写已给的字段）：`sectionId` ↔ `sceneId`、`targetSectionId` ↔ `targetSceneId`；接口返回与写入均带新旧字段
- 验收标准更新时归属移动同时认 `sceneId` 与 `sectionId`（给其一即按新归属走，含空串移回课时级）
- 单测与集成：`domain_test.go`、`handler_test.go` 补环节新旧路由等价与字段双写断言

## [0.3.1-alpha.2] - 2026-12-31

### Added

- 课程大纲 `Outline`（原 `Blueprint` 实体改名，字段 `chapters[]` 与主键 `courseId` 不变；`Blueprint` 留别名到收口）与课时大纲 `Lesson.Outline`（`json:"outline,omitempty"`，与 `blueprint` 同形）

### Changed

- 新增 `GET / PUT /courses/{courseId}/outline`，与 `/blueprint` 同 `BlueprintStore` 同存储、同响应
- 课时读写 `outline` ↔ `blueprint` 双读双写（`NormalizeLessonOutline`，只补缺的一侧、不改写已给的字段）；课时列表 `GET /lessons`、`GET /lessons/{id}` 返回均带 `outline`
- 计划组装的提示词与条数核对 `checks` 改按 `outline` 读（新旧等价）；课时顺序仍由大纲摊平，分组与顺序不变
- 解除对 `quanttide-course-toolkit` 的依赖：`Scene` / `Criterion` / `Step` / `Choice` / `Fallback` 与路由模板改由本仓 `internal/domain` 定义（字段与 JSON 标签不变），`go.mod` 去掉该依赖
- 单测与集成：`domain_test.go`、`handler_test.go`、`cmd/server/main_test.go` 补大纲新旧字段与新旧路由等价断言

## [0.3.1-alpha.1] - 2026-12-31

### Added

- 目标 `goal`（卡片列表）：课程 `Course.Goal` 与课时 `Lesson.Goal`，收编原课程 / 课时的需求（`requirement`）与意图（`intent`）

### Changed

- 归一化双读双写（`NormalizeCourseGoal` / `NormalizeLessonGoal`，只补缺的一侧、不改写已给的字段）：读旧字段汇总成 `goal`；写 `goal` 回落旧字段（课程 `requirement` 收下全部卡片、`intent` 留空；课时第 1 张卡落 `requirement`、第 2 张落 `intent`）。课程与课时的读接口返回均带 `goal`
- 计划组装的提示词改按 `goal` 输出「课时目标」（多张标 `课时目标 1 / 2`），`SystemPrompt` 口径同步改为课时目标；缓存键仍按提示词 SHA-256
- 单测与集成：`domain_test.go`、`handler_test.go`、`compose_test.go` 补双读双写等价与新旧提示词一致的断言

### Notes

- 兼容 patch 段：旧字段 `requirement` / `intent` 保留、行为不变，收口 minor 才删；预发布拆分见根 `TODO.md`、正式发布计划见根 `ROADMAP.md`

## [0.3.0] - 2026-12-23

### Added

- 学年字典 `Level`：`key`（唯一且不可改）/ `label?` / `sortOrder` / `enabled?`；初始 `大一 → 大二 → 大三 → 大四 → 研一 → 研二`
- `/levels` 读写接口：`GET` / `POST` / `PUT` / `DELETE`，写入面沿用 admin 鉴权、ETag 与审计；被课程引用的字典项拒绝删除或停用并返回引用课程
- 上架三门研究生新课：`高级微观经济学` / `高级宏观经济学` / `高级计量经济学`（`level: 研一`，`online: true`）；高级计量含 17 课时 / 51 场景 / 68 验收标准与 9 章课程蓝图

### Changed

- `Course.level` 改为学年字典 key（空值表示未指定学年；写入校验必须命中启用中的字典项）；存量课程按 通识→大一、学科→大二、领域→大三、职业→大四 迁移
- 迁移脚本 `cmd/migrate-levels`：默认 dry-run，`-apply` 写回并清除 `difficulty`
- 从 `0.3.0-beta.1` 跳过 rc 直接定版正式版（按用户指示），与 `lite/v0.2.0`、`studio/v0.2.0`、`cli/v0.3.0` 同批发布

### Removed

- `Course.difficulty` 字段与段位（通识/学科/领域/职业）、难度（入门/进阶/实训）硬编码枚举

### Notes

- 破坏性版本：`v0.2.x` 不承载语义变更；下游 qtclass provider `0.6.0` 与 lite `0.7.0` 切 `/content` v4 另行规划推进（`/levels` 已可用）

## [0.3.0-beta.1] - 2026-12-23

### Changed

- 进入 beta：按用户指示直接对生产桶执行数据演练（跳过 staging）。15 门存量课程 `level` 切学年（大一 6 / 大二 2 / 大三 5 / 大四 2）、`difficulty` 清零，`levels.json` 初装六项（大一…研二）
- 生产上架三门研究生新课：`高级微观经济学` / `高级宏观经济学` / `高级计量经济学`（`level: 研一`，`online: true`），内容取自 gallery 仓；高级计量含 17 课时 / 51 场景 / 68 验收标准与 9 章课程蓝图，高级微观与高级宏观先落课程卡与模块

### Notes

- 无代码变更（代码同 `0.3.0-alpha.1`）；线上 `/qtclass/content` 需待课堂 `0.6.0` 与 lite `0.7.0` 同窗切 `/content` v4 才恢复

## [0.3.0-alpha.1] - 2026-12-23

### Added

- 学年字典对象 `Level`（`key` / `label?` / `sortOrder` / `enabled?`）与 `/levels` 读写接口：初装大一 / 大二 / 大三 / 大四 / 研一 / 研二；写入面沿用 admin 鉴权与 ETag 护栏
- 字典护栏：`key` 唯一且不可改；被课程引用的字典项拒绝删除或停用并返回引用课程；`Course.level` 写入改为引用校验（必须命中启用中的字典 key）
- 迁移脚本 `cmd/migrate-levels`：存量段位 level 映射为学年 key，清掉 `difficulty`；默认 dry-run 打印可核对计划，`-apply` 才写回

### Changed

- `Course.level` 取值域改为学年 key，学年可在后台维护（不再硬编码）；新增研究生课程（`高级微观` / `高级宏观` / `高级计量`）可直接用 `研一`

### Removed

- 删除 `Course.difficulty` 字段与段位（通识/学科/领域/职业）、难度（入门/进阶/实训）硬编码口径

## [0.2.5] - 2026-12-22

### Fixed

- 课时列表的 `ETag` 改为合并后再哈希：此前把课时表与蓝图表两个带引号的 ETag 直接拼在一起（`"a""b"`），不是合法 entity-tag

### Changed

- 从 `0.2.5-rc.1` 晋级正式版：课时列表顺序取自课程蓝图，生产验证 AI编程课四章四课归位、其余在架课程顺序未变

## [0.2.5-rc.1] - 2026-12-22

### Changed

- 课时列表顺序改为取自课程蓝图：章序在前、章内序在后摊平成一份课时顺序（`GET /lessons` 按课程分组、组内同序）；蓝图未列出的课时排末尾、按 ID 兜底，课程没有蓝图时整门按 ID。顺序只有一处实现，课程页 / 课堂 / CLI 零改动即拿到同一份顺序
- 课时列表的 `ETag` 合并课时表与蓝图表快照：改蓝图同样让课时列表的缓存失效
- 调序不改课时实体：顺序写在课程蓝图（`PUT /courses/{courseId}/blueprint`），不新增字段、不新增调序接口

## [0.2.5-beta.1] - 2026-12-22

### Changed

- 从 `0.2.5-alpha.3` 晋级 beta：`Course.examples` 对外契约冻结；无代码变更

## [0.2.5-alpha.3] - 2026-12-21

### Added

- 课程实体新增 `examples`（课程详情页示例：`title` / `action` / `url` / `note`），随课程 CRUD 读写；原 qtclass 侧车 `course/examples.json` 归位课程云

### Changed

- 课程示例归课程云持有，qtclass 侧车彻底移除；示例经课程云实体随 `/content` 下发

## [0.2.5-alpha.2] - 2026-12-19

### Changed

- 存储层接入 `quanttide-core-toolkit/packages/go` `v0.1.0-alpha.5`：删除本地 `BaseStore` / `OSSStore` 泛型骨架，七类领域存储改为 core `repo.Collection` + 快照适配器；`{table}.json` 快照格式、对象键、60 秒缓存、ID 续号、ETag 与级联回滚语义不变
- 课程 CRUD handler 改用 core `crud.Handler`（校验、错误映射与 ETag 护栏），删除本地 `CRUDHandler`；写入与响应契约不变
- seed / seed-catalog 改用具体领域存储类型

## [0.2.5-alpha.1] - 2026-12-18

### Added

- 课程实体新增展示与编排字段：`icon` / `badge` / `badgeClass` / `difficulty` / `audience` / `modules` / `stages`（原 qtclass 侧车 course-meta 归位课程云）
- 课时实体新增展示投影字段：`liteId` / `description` / `kicker` / `phase` / `lede` / `steps` / `tip` / `foot` / `type` / `duration`（原 qtclass 侧车 lesson-display 归位课程云）
- 课程与课时 Update 同步保存上述字段（内存 store 与 OSS 快照）

### Changed

- 课程展示与课时展示不再由 qtclass 侧车提供，课程云成为课程内容与展示投影的唯一事实源

## [0.2.4] - 2026-12-18

### Added

- 课程新增 `online` 上架开关（bool，缺省 false）：课堂只下发 `online: true` 的课程
- 课时新增 `status` 上架状态（`draft` / `published`，新建默认 `draft`）：课堂只下发 `published` 课时；PUT 省略 `status` 保留原状态，非法值回 400
- 方案组装接口（课程域规格 alpha.4）：课程与课时增加教学层字段——课程需求/意图（卡片列表）、课时需求/意图（卡片）、课时蓝图（场景骨架、验收文案、约束）；新增课程蓝图 `GET/PUT /courses/{courseId}/blueprint`、例子 `GET/PUT /courses/{courseId}/examples[/{version}]`、提示词预览 `GET /courses/{courseId}/prompt/{example}/{lessonId}`、计划 `POST/GET /courses/{courseId}/plans`（章名/课时 ID/all 范围，条数核对 `checks` 随响应返回）
- 大模型组装：`internal/llm` OpenAI 兼容客户端（`LLM_API_KEY` / `LLM_BASE_URL` / `LLM_MODEL`，缺省回退 `DEEPSEEK_API_KEY`），`internal/compose` 提示词组装、条数核对、槽位不残留与提示词哈希内存缓存；未配密钥或上游失败回 502
- 存储新增蓝图/例子/计划三张表（内存与 OSS/local 共用同一套表结构），`storeSet` 统一装配七类 store

### Changed

- 删除级联与回滚：`DELETE /courses/{id}` 连带删除其下课时的场景与验收标准，`DELETE /lessons/{id}` 连带删除其下场景与验收标准；跨表删除任一步失败按原 ID 回填，整体回滚。
- `PUT /criteria/{id}` 支持移动归属：显式给出 `sceneId`（空串表示移到课时级）就按新归属保存，目标场景不属于本课时返回 400 `scene not in this lesson`；未给 `sceneId` 沿用原归属，已有引用不动。

## [0.2.4-alpha.1] - 2026-12-18

### Added

- 课程新增 `online` 上架开关（bool，缺省 false）：课堂只下发 `online: true` 的课程
- 课时新增 `status` 上架状态（`draft` / `published`，新建默认 `draft`）：课堂只下发 `published` 课时；PUT 省略 `status` 保留原状态，非法值回 400

### Changed

- 删除级联与回滚：`DELETE /courses/{id}` 连带删除其下课时的场景与验收标准，`DELETE /lessons/{id}` 连带删除其下场景与验收标准；跨表删除任一步失败按原 ID 回填，整体回滚。
- `PUT /criteria/{id}` 支持移动归属：显式给出 `sceneId`（空串表示移到课时级）就按新归属保存，目标场景不属于本课时返回 400 `scene not in this lesson`；未给 `sceneId` 沿用原归属，已有引用不动。

## [0.2.3-alpha.1] - 2026-12-16

### Added

- **方案组装接口**（课程域规格 alpha.4）：课程与课时增加教学层字段——课程需求/意图（卡片列表）、课时需求/意图（卡片）、课时蓝图（场景骨架、验收文案、约束）；新增课程蓝图 `GET/PUT /courses/{courseId}/blueprint`、例子 `GET/PUT /courses/{courseId}/examples[/{version}]`、提示词预览 `GET /courses/{courseId}/prompt/{example}/{lessonId}`、计划 `POST/GET /courses/{courseId}/plans`（章名/课时 ID/all 范围，条数核对 `checks` 随响应返回）。
- **大模型组装**（内核沿用实验室验证）：`internal/llm` OpenAI 兼容客户端（`LLM_API_KEY` / `LLM_BASE_URL` / `LLM_MODEL`，缺省回退 `DEEPSEEK_API_KEY`），`internal/compose` 提示词组装、条数核对、槽位不残留与提示词哈希内存缓存；未配密钥或上游失败回 502。
- 存储新增蓝图/例子/计划三张表（内存与 OSS/local 共用同一套表结构），`storeSet` 统一装配七类 store。

## [0.2.2] - 2026-12-16

### Changed

- 种子脚本不再为课时写课件路径（`Lesson.content`）；暂未开放课程占位课时补上所属 `lessonId` 与场景正文，保持结构化课时 + 场景

## [0.2.1] - 2026-12-15

### Changed

- CORS 放行 `Authorization` 与 `If-Match` 请求头，支持课程云 Studio 从浏览器直连写入面

### Fixed

- 场景 PUT 完整持久化：`lessonId` / `slug` / `body` / `fallback` / `sortOrder` / `criteria` 不再被更新接口静默丢弃
- 删除场景级验收标准时同步从 `Scene.criteria` 清掉引用 ID，避免场景侧悬挂引用

## [0.2.0] - 2026-12-15

### Added

- **写入面鉴权**：POST/PUT/DELETE 经 qtcloud-auth `/userinfo` 核对 `role=admin`（未登录/无效凭据 401，非管理员 403，身份云不可用 502）；读接口保持公开
- **ETag 乐观并发护栏**：读写响应返回表快照 ETag（背后整份对象的 SHA-256）；PUT 带 `If-Match` 且过期回 412，不带则直接覆盖
- **写入校验**：Lesson 的 `courseId` 必填且课程存在；Scene 的 `lessonId` 必存在；Criterion title 全局唯一（跨课时同名 409）、更新时保留原归属
- **跨实例读缓存**：OSSStore 懒加载缓存 60 秒过期重拉，另一实例写入后本实例不再永久陈旧
- 依赖 toolkit 稳定版 `go/v0.1.0`

### Fixed

- 课时列表顺序确定：`GET /lessons`、`GET /courses/{courseId}/lessons` 改按 ID 升序（自增 ID 按数值比较，`less-2` 在 `less-10` 前）——beta.1 删掉课时 `sortOrder` 后，原 `sortedBySortOrder` 恒判相等、顺序落回 map 遍历序，每次请求顺序都可能不同

### Changed

- `GET /courses` 改用同一 ID 排序器（固定 slug ID 按字典序，行为不变）
- 清掉引用已删字段的注释与种子脚本死参数（`sortedBySortOrder` 注释收窄到 Scene、`main.go`、`cmd/seed`、`cmd/seed-catalog`），测试载荷/断言对齐 beta.1 契约（去掉 `status` / `sortOrder` / `slug`）

## [0.2.0-alpha.1] - 2026-12-13

### Changed

- **对齐 toolkit `go/v0.1.0-beta.1`**：课程只留 `id` / `title` / `name` / `level` / `description`，课时只留 `title` / `id` / `courseId` / `content`。课程列表改按 ID 排序（ID 是自增序号，建课顺序即顺序）；课时不再存验收标准副本，按 `lessonId` 现查 `Criterion`；种子脚本按新字段写入（课件路径落进 `content`，不再生成 `slug`）。

## [0.1.4] - 2026-12-09

### Changed

- **业务数据全部出仓、进 OSS**：视频课时源从仓内 `data/vibe-coding` 改为数据桶 `source/vibe-coding/`（`seed --dir` 支持 `oss://桶/前缀`，store=oss 且不传时默认取它，新增 `OSS.DownloadPrefix` 落地到临时目录）；`seed-catalog` 的课程目录与生产实习内容改为读 `source/catalog/courses.json` 与 `source/catalog/prod-internship.json`，删掉 `go:embed` 与 `courseSpecs`/`otherLessons` 字面量；`seedVideo` 不再硬编码课程名/简介/阶梯序号，课程由 `--profile` 从 profile 仓 README 建，缺课时报错退出
- 删除仓内 `data/` 与 `cmd/seed-catalog/data/`；`deploy-provider.yml` 的 seed 去掉 `--dir ./data/vibe-coding`

## [0.1.1-alpha.7] - 2026-12-05

### Fixed

- `PUT /lessons/{id}` 更新自己时不再 409：标题唯一性检查排除自身 ID（此前用 CLI 改课时标题/正文必然被自己的标题顶掉）
- `seed --profile` 跳过 `.git` 等点开头目录：profile 是 git 子模块，此前把 `.git` 当成一个课程建进了存储

## [0.1.1-alpha.6] - 2026-12-05

数据与镜像分离：镜像只跑服务、不带内容；内容由 seed 写入数据桶（OSS），服务从存储读出。

### Added

- CORS 中间件：站点（lite）与服务（FC）不同源，浏览器直接 fetch 需要放行（`Access-Control-Allow-Origin: *`，OPTIONS 204）
- `seed --overwrite`：课件改了删旧重建（默认跳过已存在课时，保持幂等）
- 固定课时 ID（`<课程目录>-<课时目录>`，如 `vibe-creating-lesson1-hello-world`）：lite 用它定位课时，重灌不漂移

### Changed

- **数据不进镜像**：Dockerfile 去掉 `COPY data/vibe-coding` 与启动期 seed，镜像实测只起服务；课程内容改由部署流程（`deploy-provider.yml` 的 Load course content 步骤）写入 OSS
- 课程按 ID 复用：`vibe-coding`、`data-engineering` 等已有课程挂课时不改名，避免同一门课出现两条记录
- `seed --profile <data/profile>`：直接吃课件事实源的各课时 `index.json`（title/description/scenes/exception/acceptance），课程名取 `topic/README.md` 一级标题，课名从"课程名 — 课时N：课时名"剥出；图文课时与视频课时（`--dir`）两种种子并存
- 本地端到端校验通路：`QTCLOUD_COURSE_STORE=local` 后端（seed 写 `{table}.json`，服务端直接读），此前本地只有 memory/oss 两种，seed 的 local 写出无人能读

### Changed

- 依赖 `quanttide-course-toolkit/packages/go` 升到 v0.1.0-alpha.4：Scene 带 `body`（正文）/ `fallback`（救援方案）/ `sortOrder`（场景顺序），Lesson 带 `method` / `onFail`（验收配置）
- `POST /lessons/{id}/criteria`、`POST /scenes/{id}/criteria` 写入后回填归属侧的 `criteria` 引用（此前只有 Criterion 指归属，归属找不到自己的标准）
- `GET /lessons/{id}/scenes`、`GET /courses/{id}/lessons` 按 `sortOrder` 升序返回；空集合返 `[]` 不再 `null`

## [0.1.1-alpha.5] - 2026-08-27

### Changed

- 领域模型改为复用 course-toolkit（packages/go v0.1.1-α3 alpha.3）：type alias 替代本地重复定义，单一事实源归位
- 路由注册改引 toolkit Route* 常量，消除手写路由字符串

## [0.1.1-alpha.4] - 2026-08-28

### Added

- 验收标准升格为一等实体：新增 Criterion{id, lessonId, title, description}（id/title 学习云同源直连，description 为课程侧事实源），`/lessons/{lessonId}/criteria` CRUD + `GET /criteria` 全局清单；OSS 持久化同步（criteria 表）

### Changed

- Acceptance 由文字字段改为标准 ID 引用列表（criteria []string）——对齐 qtclass `docs/dev-guide/provider.md` 快照协议
- **破坏性**：公开 API 取消 `/v1` 前缀，路径统一为资源根路径（`GET /courses` 等）；文档清单见 `docs/api-references/provider.md`
- **破坏性**：删除 Program 与 Phase 模型（课程树简化为三级 Course → Lesson → Scene，Lesson 归属课程并携带 sortOrder）、删除播放器适配 API（/player-data 与 icon/badge 等展示字段——组装职责移交 qtclass provider）、删除 `/video` 静态服务与 VIDEO_DIR；seed/seed-catalog 同步重写
- 验收标准支持场景级挂载：Criterion 新增可选 sceneId，`/scenes/{sceneId}/criteria` 子路由
- Acceptance 结构裁剪：删除嵌套验收对象与 method/on_fail 字段，Lesson/Scene 直接持 `criteria []string` 标准 ID 引用列表


## [0.1.1-alpha.3] - 2026-08-27

### Changed

- 无代码变更（与 0.1.1-alpha.2 同内容）：alpha.2 部署因 CI 并发排队中断，重发布触发 Deploy Provider 重新部署

## [0.1.1-alpha.2] - 2026-08-26

### Added

- 验收标准模型：Lesson/Scene 加 Acceptance{criteria, method, on_fail}（课时总验收 + 场景级每步判定——两层同构；Course 不加——课程完成 = 课时全过）

## [0.1.1-alpha.1] - 2026-08-26

### Changed

- 持久化从 SQLite 更换为 OSS 对象存储（每表单对象全量原子写 + 懒加载缓存——解决 FC 无持久化）
- 配置：QTCLOUD_COURSE_STORE=oss|memory（默认 memory）+ QTCLOUD_OSS_*（桶 qtcloud-course-provider）
- seed/seed-catalog 适配 OSS——Dockerfile 启动链 seed → seed-catalog → server

## [0.1.0] - 2026-08-01

### Removed
- 移除 LMS 班级能力（迁移至 `qtcloud-learn`，见其 ROADMAP v0.5）：`class.go`（domain / store / handler）、`/classes` 路由与相关测试

## [0.0.2] - 2026-07-13

### Added
- 新增 Phase 阶段模型及视频静态服务
- 新增 Scene/Choice 互动课时模型
- 初始化 Go 服务端架构
- 添加项目 README 文档

### Changed
- 将 Course 和 Lesson 重构为独立资源模块
- 提升代码测试覆盖率至 98.8%
- 注册 provider 发布范围并更新 CHANGELOG 历史条目
- 更新依赖锁与版本配置

### Removed
- 移除 CHANGELOG 中 AI 自动生成的 0.1.0 条目
## [0.0.1] - 2026-07-11

### Added
- 新增服务端初始化及 Scene/Choice 互动课时模型

### Changed
- 重构 Course/Lesson 为独立资源
- 优化测试覆盖率至 98.8%
- 注册 provider 发布范围

### Removed
- 移除 CHANGELOG 中自动添加的 0.1.0 条目
