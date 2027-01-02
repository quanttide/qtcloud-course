# TODO — qtcloud-course 预发布版本

本文件只写**预发布版本**（`-alpha.N` / `-beta.N` / `-rc.N`）的可动手条目；正式发布范围、验收与预发布规则见 [ROADMAP.md](ROADMAP.md)，现状只看 [STATUS.md](STATUS.md)。本仓没有预发布版本的 scope（docs / tests / 主仓 / 批次一收口）不写在这里，步骤在 ROADMAP。预发布版本号是建议，由用户拍板；AI 不改版本字段、不打 tag、不部署。

## 预发布环境 staging（已就绪）

预发布环境已建并首次上线（事实与回读见 [STATUS.md](STATUS.md)）。

- 环境边界：GitHub Environment `staging`（无保护规则）；基域 `quanttidetech.com`；四站 `course.cloud.quanttidetech.com` / `lite.course.cloud.quanttidetech.com` / `studio.course.cloud.quanttidetech.com` / `docs.course.cloud.quanttidetech.com`；网关 `api.quanttidetech.com/qtcloud-course`（60 条路由）；FC `qtcloud-course-staging`；state key `qtcloud-course/staging.tfstate`；桶 `qtcloud-course-staging-data` / `-site` / `-lite` / `-studio` / `-docs`；staging 不碰 prod 资源。
- 触发：五个 Deploy workflow 均为 GitHub Release `published` 触发，rc 预发布（tag 含 `-rc.`）→ staging（Environment staging），alpha/beta 预发布不部署云上，正式 Release → prod；配置由该判据分流，每端 job 只响应本端 tag 前缀。
- 首次预发布（2027-01-02，均 success）：`provider/v0.3.1-alpha.7`（run `53299307249`）、`lite/v0.2.2-alpha.1`（run `53299817858`）、`site/v0.1.5-alpha.1`（run `53299866347`）、`studio/v0.2.1-alpha.2`（run `53299914869`）、`docs/v0.2.1-alpha.1`（run `53299963615`）；四域证书 Let's Encrypt，四站与网关回读 200。

### staging 种子数据

- [ ] staging 课程数据为空（`courses` / `lessons` 均 0 条，`levels` 6 条），需灌种子数据才能演练课程流程（未做，待定）

## provider 0.3.1 — 术语与结构兼容改名（全套，一个版本）

一个版本把全套新词上齐；alpha 按块推进，每块部署后回读，全部通过后进 beta → rc → 定版。

### provider 0.3.1-alpha.1 — 目标 goal（已发 2026-12-31）

- [x] `internal/domain/teaching.go`：加 `Goal`（卡片列表，与 `Requirement`/`Intent` 同形）；旧类型留到收口
- [x] `internal/domain/course.go`：`Course.Goal`、`Lesson.Goal`（`json:"goal,omitempty"`）；旧 `Requirement`/`Intent` 注释标 deprecated
- [x] 归一化函数：读时旧两字段汇总成 `goal`（课程 `requirement.cards` + `intent.cards`，课时两张 Card 合一）；写 `goal` 同步落旧两字段，写旧字段汇总落 `goal`
- [x] `internal/handler/course.go`、`lesson.go`：读写走归一化；ETag 表快照口径不变
- [x] `internal/compose/compose.go`：`Prompt` / `Compose` 读 `lesson.Goal`，提示词文本与旧行为一致；缓存键按 `goal` 算
- [x] `internal/store`：`courses` / `lessons` 快照落 `goal`；`cmd/seed` 与 `tests/fixtures/*.json` 同步
- [x] 测试：`domain_test.go`、`handler_test.go`、`compose_test.go` 加双读双写等价断言；`go test ./... -count=1 -cover` 过
- [x] 出口（2026-12-31 部署回读）：Deploy Provider run `52908287814` success；`/courses` 200（18 门，4 门有旧字段并带汇总 `goal`）、`/lessons` 200（91 条，53 条带 `goal`），新旧字段并存

### provider 0.3.1-alpha.2 — 大纲 outline

- [x] `internal/domain/teaching.go`：`Blueprint` 实体改名 `Outline`（字段 `chapters[]` 不变，主键仍 `courseId`），`Blueprint` 留别名到收口
- [x] `internal/domain/course.go`：`Lesson.Outline`（`json:"outline,omitempty"`，与 `Blueprint` 同形）；旧 `Blueprint` 注释标 deprecated
- [x] `internal/handler/blueprint.go`：加 `GET / PUT /courses/{courseId}/outline`，与 `/blueprint` 同 `BlueprintStore` 同存储
- [x] `internal/handler/lesson.go`：写入时 `outline` ↔ `blueprint` 双写；读时旧字段缺失则由另一侧补齐
- [x] 归一化：`NormalizeLessonOutline`、`NormalizeLessonOutlineCourse`（与 goal 同法，只补缺的一侧）
- [x] 课时顺序仍由大纲摊平（`GET /lessons` 分组与顺序不变），加断言
- [x] 测试：`domain_test.go`、`handler_test.go`、`cmd/server/main_test.go` 加新旧大纲路由与字段等价断言；`go test ./... -count=1 -cover`、`go vet ./...` 过
- [x] 出口：部署后回读 `/courses/{id}/outline`、`/blueprint` 等价，`/lessons` 带 `outline` 与 `blueprint`；通过后开下一块
- [x] 出口（2026-12-31 部署回读）：Deploy Provider run `52933755390` success；`/lessons` 200（91 条，59 条带 `outline` 与 `blueprint`，新旧字段并存）；网关补登 `/qtcloud-course/courses/{courseId}/outline` 路由（qtcloud-platform 提交 `c0870c1`）后回读 200，且与 `/blueprint` 响应一致（1170 字节，advanced-econometrics）

### provider 0.3.1-alpha.3 — 环节 section

- [x] `internal/domain/course.go`：`Section = course.Section` 别名与 `Scene` 并存
- [x] `internal/handler/scene.go`：加 `/lessons/{id}/sections`（GET / POST）、`/sections/{id}`（GET / PUT / DELETE），与 `/scenes` 同 `SceneStore` 同存储
- [x] 写入 / 读取：`sectionId` ↔ `sceneId`、`targetSectionId` ↔ `targetSceneId` 双写（选项与验收标准归属）
- [x] 归一化：`NormalizeSectionScene`（场景实体双写）与选项 / 归属字段的归一化
- [x] 测试：`scene_test.go`（新建或在 `handler_test.go` 内）加 `/sections` 与 `/scenes` 等价断言；`go test ./... -count=1 -cover` 过
- [x] 出口：部署后回读 `/lessons/{id}/sections` 与 `/scenes` 等价、`/lessons` 的验收标准归属字段双通
- [x] 出口（2026-12-31 部署回读）：Deploy Provider run `52936858640` success；`/lessons/{id}/sections` 与 `/lessons/{id}/scenes` 均 200 且结果相等（advanced-econometrics-00-workflow，3 条）；`/sections/{id}` 200；`/lessons/{id}/criteria` 的 `sceneId` 与 `sectionId` 双写相等

### provider 0.3.1-alpha.4 — 评分细则 rubric

- [x] `internal/domain/scene.go`：`Rubric = Criterion` 别名与 `Criterion` 并存（与 `Section = Scene` 同处定义）
- [x] `internal/handler/criterion.go`：加 `/rubrics`（全局清单）、`/rubrics/{id}`（GET / PUT / DELETE）、`/lessons/{id}/rubrics`、`/sections/{id}/rubrics`，与旧 `/criteria` 子路由同存储（表 `cri` / `criteria` 复用）
- [x] 写入 / 读取：`rubricIds` ↔ 环节的 `criteria` 双写；`points` 缺省保留、不强制
- [x] 归属规则不变：课时级（无 `sceneId` / `sectionId`）为总评，环节级为分项；移动归属只改 `sceneId` / `sectionId`
- [x] 测试：评分细则 CRUD、`points` 可空与有值、归属移动、级联删除（删课程 / 课时）断言；`go test ./... -count=1 -cover` 过
- [x] 出口：部署后回读 `/rubrics`、`/lessons/{id}/rubrics`、`/sections/{id}/rubrics` 与旧 `/criteria` 等价
- [x] 出口（2026-12-31 部署回读）：Deploy Provider run `53278531789` success；FC 直连回读 `/rubrics` 与 `/criteria` 均 200 且 424 条逐条相等（`/lessons/advanced-econometrics-00-workflow/rubrics` 4 条、`/sections/advanced-econometrics-00-repro-dir/rubrics` 1 条）；公网 `api.quanttide.com/qtcloud-course/rubrics` 仍 404，待网关补登 8 条 rubric 路由

### provider 0.3.1-alpha.5 — 案例 case 与教案 lessonPlan

- [x] `internal/domain/teaching.go`：`Case` / `CaseLesson`（`Example` / `ExampleLesson` 新名）、`LessonPlan` / `LessonPlanLesson`（`Plan` / `PlanLesson` 新名），旧类型留别名到收口
- [x] `internal/handler/example.go`：加 `/courses/{id}/cases`、`/cases/{version}`，与 `/examples` 同存储（表 `ex` / `examples`）
- [x] `internal/handler/plan.go`：加 `/courses/{id}/lesson-plans`（GET / POST），与 `/plans` 同存储（表 `plan` / `plans`）；`checks` 条数守恒沿用
- [x] `internal/compose/compose.go`：产物类型双写（`PlanLesson` 与 `LessonPlanLesson` 同形）
- [x] 测试：案例 / 教案路由与旧路由等价、条数守恒 `checks` 断言；`go test ./... -count=1 -cover` 过
- [x] 出口：部署后回读 `/courses/{id}/cases`、`/courses/{id}/lesson-plans` 与旧 `/examples`、`/plans` 等价
- [x] 出口（2026-12-31 部署回读）：Deploy Provider run `53279191428` success；FC 直连回读 `vibe-coding`：`/cases` 与 `/examples` 均 200、2 条相等，`/cases/game` 与 `/examples/game` 相等，`/lesson-plans` 与 `/plans` 均 200、3 条相等（`checks` 6/6、5/5）；公网新路径待网关补登（alpha.4 的 8 条 rubric 路由 + 本轮 5 条 case / lesson-plan 路由）

### provider 0.3.1-alpha.6 — 备课预览别名与弃用标记

- [x] `internal/handler/plan.go`：加备课预览别名（与 `/prompt/{example}/{lessonId}` 等价，路径名实现时定），参数解 `case` 名
- [x] 旧字段 / 旧路由响应加 `Deprecation` 响应头与注释说明：`requirement`、`intent`、`blueprint`、`sceneId`、`targetSceneId`、`criteria`，以及 `/blueprint`、`/scenes`、`/criteria`、`/examples`、`/plans`、`/prompt/...`；行为不变、不删
- [x] 测试：旧词仍 200 且带 `Deprecation` 头；`go test ./... -count=1 -cover` 过
- [x] 出口：全套新词可用、旧词行为不变；通过后进 beta
- [x] 出口（2026-12-31 部署回读）：备课预览别名定为 `GET /courses/{courseId}/lesson-plans/preview/{case}/{lessonId}`；Deploy Provider run `53279883096` success；FC 直连 `vibe-coding`：`/blueprint`、`/examples`、`/plans`、`/prompt/game/vibe-coding-lesson2-coffee-shop` 均 200 且带 `Deprecation: true`，`/cases`、`/lesson-plans`、`/lesson-plans/preview/game/...` 均 200 不带该头且与旧路径响应逐字节相等；`advanced-econometrics-00-workflow` 的 `/scenes`、`/criteria` 带 `Deprecation: true`，`/sections`、`/rubrics` 不带，响应相等

### provider 0.3.1-beta.1 — 生产数据核对

- [x] 部署后回读生产桶：`courses` / `lessons` 快照含 `goal` / `outline` / `blueprint`，`sections` / `rubrics` / `cases` / `plans` 新旧字段齐全
- [x] 逐条回读：`/courses`、`/courses/{id}/outline`、`/lessons/{id}/sections`、`/lessons/{id}/rubrics`、`/courses/{id}/cases`、`/courses/{id}/lesson-plans` 200 且新词字段存在；旧字段行为不变
- [x] 出口：生产核对通过；交用户定版再进 rc（可跳，须用户明示）
- [x] 出口（2026-12-31 生产回读）：FC 直连全量核对通过 —— `/courses` 18 门：4 门带 `goal` 且与旧 `requirement` / `intent` 并存，14 门两项皆无（未填）；`/lessons` 99 条：59 条 `outline` 与 `blueprint` 并存（40 条大纲未填），57 条 `goal` 与旧字段并存（42 条目标未填）；54 个课时共 272 个环节，其中 51 个带引用且 `rubricIds` 与 `criteria` 全等，0 处不一致（生产无 `choices` 数据）；`/rubrics` 与 `/criteria` 均 424 条全等，0 条 `sceneId` ≠ `sectionId`（51 条环节级）；`/courses/advanced-econometrics/outline` 9 章与 `/blueprint` 相等；`vibe-coding` 的 `/cases` 2 条、`/lesson-plans` 3 条与 `/examples`、`/plans` 相等

### provider 0.3.1-rc.1 — 终验与发布前回读

- [ ] `go test ./... -count=1 -cover`、`go vet ./...` 全过；字段冻结不再改
- [ ] 出口：发布前回读通过；交用户定版 `provider/v0.3.1`

### provider 0.4.0-alpha.1 — 收口删旧

- [ ] 删 `Requirement` / `Intent`、`LessonBlueprint`、`Blueprint`、`sceneId` / `targetSceneId`、`criteria`、`Example`、`Plan` 旧类型与旧字段，只留 `goal` / `outline` / `lessonOutline` / `section` / `sectionId` / `targetSectionId` / `rubric` / `rubricIds` / `case` / `lessonPlan`
- [ ] 删旧路由（`/blueprint`、`/scenes`、`/criteria`、`/examples`、`/plans`、`/prompt/...`）与 `Deprecation` 头；旧词调返 404 / 400
- [ ] `cmd/seed` 与 `tests/fixtures/*.json` 换新字段
- [ ] 出口：`go test ./... -count=1 -cover` 过、旧词 404 / 400 回读；交用户定版再进 beta

### provider 0.4.0-beta.1 — 生产数据核对

- [ ] 先备份生产桶；核对 `goal` / `outline` / `points` / `rubricIds` 齐全；回读旧词调 404 / 400
- [ ] 出口：生产回读通过；交用户定版再进 rc（可跳，须用户明示）

### provider 0.4.0-rc.1 — 七端联验

- [ ] studio / lite / cli / site / tests 收口版本同批预发布并回读
- [ ] docs 收口版同批预发布，`myst build --html` 与链接自检过
- [ ] 出口：七端联验通过；交用户拍板七端同批定版

### studio 0.2.1-alpha.1 — 改名跟随（字段、路由、文案一次做完）

- [x] `studio/lib/models/studio_models.dart` 加 `Goal` / `Outline` / `Section` / `Rubric`（含 `points`）/ `Case` / `LessonPlan`
- [x] `studio/lib/services/course_api.dart` 写走新路由、读新路由回退旧
- [x] `widgets/{criterion_dialog,lesson_workspace,scene_editor,scene_view,course_scheme_panel}.dart`、`screens/studio_screen.dart` 调用换新
- [x] 界面文案换新（`lesson_workspace.dart`、`scene_editor.dart`、`scene_view.dart`、`course_scheme_panel.dart`、`studio_screen.dart`、`theme/studio_theme.dart`）：环节编辑器、环节展示页、评分细则、课程大纲、教案、备课
- [x] `tests/test_studio.py` 关键字对齐 + 双通
- [x] 出口：Flutter 测试过、对 `provider/v0.3.1` 回读通过；交用户定版 `studio/v0.2.1`
- [x] 出口（2026-12-31 发布回读）：`studio/v0.2.1-alpha.1` 提交 `fcdd49c`；`flutter test` 46 项全过（含新路由 404 回退旧路由与旧字段解析断言）；Deploy Studio run `53281555598` success；回读 `https://studio.course.cloud.quanttide.com/version.json` HTTP 200 且 `version` = `0.2.1-alpha.1`，首页 HTTP 200；对已部署 provider 回读 `/courses`、`/lessons` HTTP 200

### studio 0.2.1-beta.1 — 生产联读

- [ ] 对着已部署 provider 回读课程首页、课程详情、课时工作区（旧字段仍可用）；界面无旧词残留
- [ ] 出口：回读通过；交用户定版再进 rc

### studio 0.2.1-rc.1 — 终验

- [ ] Flutter 测试全过；出口通过后交用户定版 `studio/v0.2.1`

### studio 0.3.0-alpha.1 — 收口删旧回退

- [ ] `studio/lib/models/studio_models.dart`、`lib/services/course_api.dart`：删旧字段回退与旧模型，只依赖 `goal` / `outline` / `section` / `rubric` / `case` / `lessonPlan`
- [ ] `widgets/`、`screens/` 调用收口；`tests/test_studio.py` 断言收口
- [ ] 出口：Flutter 测试过；交用户定版再进 beta

### studio 0.3.0-beta.1 — 联读新词

- [ ] 对着 `provider/v0.4.0-beta.1` 联读（旧词已 404 / 400），首页 / 课程详情 / 课时工作区回读
- [ ] 出口：回读通过；交用户定版再进 rc

### studio 0.3.0-rc.1 — 随 rc 联验

- [ ] 随 `provider/v0.4.0-rc.1` 七端联验；出口通过后随七端同批定版 `studio/v0.3.0`

### lite 0.2.1-alpha.1 — 改名跟随（字段、文案一次做完）

- [ ] `src/lite/src/api.ts` 读 `goal` / `rubric`（含 `points`）/ `section` 并回退旧字段；`App.tsx` 同步
- [ ] 课时页文案随新词（环节、评分细则）；`App.test.tsx` 对齐 + 双通断言
- [ ] 出口：`App.test.tsx` 过、对 `provider/v0.3.1` 回读通过；交用户定版 `lite/v0.2.1`

### lite 0.2.1-beta.1 — 生产联读

- [ ] 对已部署 provider 回读课程页 / 课时页；出口通过后交用户定版再进 rc

### lite 0.2.1-rc.1 — 终验

- [ ] 测试全过；出口通过后交用户定版 `lite/v0.2.1`

### lite 0.3.0-alpha.1 — 收口删旧回退

- [ ] `src/lite/src/api.ts`、`App.tsx`：删旧字段回退；`App.test.tsx` 断言收口
- [ ] 出口：测试过；交用户定版再进 beta

### lite 0.3.0-beta.1 — 联读新词

- [ ] 对着 `provider/v0.4.0-beta.1` 联读课程页 / 课时页；出口通过后交用户定版再进 rc

### lite 0.3.0-rc.1 — 随 rc 联验

- [ ] 随 `provider/v0.4.0-rc.1` 七端联验；出口通过后随七端同批定版 `lite/v0.3.0`

### cli 0.3.1-alpha.1 — 改名跟随（资源名与默认输出一次做完）

- [ ] `src/cli/src/main.rs` 加 `section` / `rubric` / `case` / `lesson-plan` 子命令与 `goal` / `outline` 字段读写（`provider.rs` 端点换新），旧子命令保留
- [ ] 输出默认新词；`tests/test_cli.py` 对齐 + 双通
- [ ] 出口：`cargo test` 过、对 `provider/v0.3.1` 回读通过；交用户定版 `cli/v0.3.1`

### cli 0.3.1-beta.1 — 生产联读

- [ ] 对已部署 provider 回读新旧子命令；出口通过后交用户定版再进 rc

### cli 0.3.1-rc.1 — 终验

- [ ] `cargo test` 全过；出口通过后交用户定版 `cli/v0.3.1`

### cli 0.4.0-alpha.1 — 收口删旧资源名

- [ ] `src/cli/src/main.rs`、`provider.rs`：删旧子命令与旧资源名；`tests/test_cli.py` 断言收口
- [ ] 出口：测试过；交用户定版再进 beta

### cli 0.4.0-beta.1 — 联读新词

- [ ] 对着 `provider/v0.4.0-beta.1` 回读命令输出；出口通过后交用户定版再进 rc

### cli 0.4.0-rc.1 — 随 rc 联验

- [ ] 随 `provider/v0.4.0-rc.1` 七端联验；出口通过后随七端同批定版 `cli/v0.4.0`

### site 0.1.5-alpha.1 — 改名跟随（文案一次做完）

- [ ] `src/site/src/data/content.json` 数字卡文案「个场景」→「个环节」、「条验收标准」→「条评分细则」
- [ ] `Anatomy.tsx` 结构图与 ARIA 换新；`App.test.tsx` 对齐
- [ ] 出口：测试过、文案无旧词残留；交用户定版 `site/v0.1.5`

### site 0.1.5-beta.1 — 联读

- [ ] 站点回读结构图与数字卡；出口通过后交用户定版再进 rc

### site 0.1.5-rc.1 — 终验

- [ ] 测试全过；出口通过后交用户定版 `site/v0.1.5`

### site 0.2.0-alpha.1 — 收口

- [ ] `src/site/src/data/content.json`、`Anatomy.tsx`、`App.test.tsx` 收口（数字按回读不改）
- [ ] 出口：测试过；交用户定版再进 beta

### site 0.2.0-beta.1 — 联读

- [ ] 站点回读结构图与数字卡；出口通过后交用户定版再进 rc

### site 0.2.0-rc.1 — 随 rc 联验

- [ ] 随 `provider/v0.4.0-rc.1` 七端联验；出口通过后随同批定版 `site/v0.2.0`
