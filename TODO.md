# TODO — qtcloud-course 预发布版本

本文件只写**预发布版本**（`-alpha.N` / `-beta.N` / `-rc.N`）的可动手条目；正式发布范围、验收与预发布规则见 [ROADMAP.md](ROADMAP.md)，现状只看 [STATUS.md](STATUS.md)。本仓没有预发布版本的 scope（docs / tests / 主仓 / 批次一收口）不写在这里，步骤在 ROADMAP。预发布版本号是建议，由用户拍板；AI 不改版本字段、不打 tag、不部署。

## 改名预发布（0.4.0 线）

### provider 0.3.1-alpha.1 — 目标 goal

- [x] `internal/domain/teaching.go`：加 `Goal`（卡片列表，与 `Requirement`/`Intent` 同形）；旧类型留到收口
- [x] `internal/domain/course.go`：`Course.Goal`、`Lesson.Goal`（`json:"goal,omitempty"`）；旧 `Requirement`/`Intent` 注释标 deprecated
- [x] 归一化函数：读时旧两字段汇总成 `goal`（课程 `requirement.cards` + `intent.cards`，课时两张 Card 合一）；写 `goal` 同步落旧两字段，写旧字段汇总落 `goal`
- [x] `internal/handler/course.go`、`lesson.go`：读写走归一化；ETag 表快照口径不变
- [x] `internal/compose/compose.go`：`Prompt` / `Compose` 读 `lesson.Goal`，提示词文本与旧行为一致；缓存键按 `goal` 算
- [x] `internal/store`：`courses` / `lessons` 快照落 `goal`；`cmd/seed` 与 `tests/fixtures/*.json` 同步
- [x] 测试：`domain_test.go`、`handler_test.go`、`compose_test.go` 加双读双写等价断言；`go test ./... -count=1 -cover` 过
- [x] 出口（2026-12-31 部署回读）：Deploy Provider run `52908287814` success；`/courses` 200（18 门，4 门有旧字段并带汇总 `goal`）、`/lessons` 200（91 条，53 条带 `goal`），新旧字段并存；待交用户定版 `provider/v0.3.1`

### provider 0.3.2-alpha.1 — 大纲 outline 与环节 section

- [ ] `internal/domain/course.go`：`Lesson.Outline`（`json:"outline"`）与旧 `Blueprint` 双写；`Blueprint` 实体改名 `Outline` 并存（主键仍 `courseId`）
- [ ] `internal/handler/blueprint.go`：加 `GET / PUT /courses/{courseId}/outline`，与 `/blueprint` 同 `BlueprintStore`
- [ ] toolkit 共享类型加 `Section`（`Scene` 新名，`SectionID` / `TargetSectionID`）——跨仓，须用户发令
- [ ] `internal/domain`：`Section` 别名与 `Scene` 并存；`sectionId` / `targetSectionId` 双写 `sceneId` / `targetSceneId`
- [ ] `internal/handler/scene.go`：加 `/lessons/{id}/sections`、`/sections/{id}`，与 `/scenes` 同存储
- [ ] 课时顺序仍由大纲摊平（`GET /lessons` 分组与顺序不变），加断言
- [ ] 出口：新旧路由回读等价、`go test` 过；交用户定版 `provider/v0.3.2`

### provider 0.3.3-alpha.1 — 评分细则 rubric

- [ ] toolkit 共享类型加 `Rubric`（`Criterion` 新名）+ `Points *int`（可空，空即原达标 / 不达标判定）——跨仓，须用户发令
- [ ] `internal/domain`：`Rubric` 别名与 `Criterion` 并存；`RubricIDs` 双写场景 `criteria`
- [ ] `internal/handler/criterion.go`：加 `/rubrics`、`/rubrics/{id}`、`/lessons/{id}/rubrics`、`/sections/{id}/rubrics`，与旧 `/criteria` 子路由同存储（表 `cri` / `criteria` 复用）
- [ ] 写入校验：`points` 缺省保留；课时级（无 `sceneId` / `sectionId`）与环节级归属规则不变
- [ ] 出口：新旧路由回读等价、`go test` 过；交用户定版 `provider/v0.3.3`

### provider 0.3.4-alpha.1 — 案例 case 与教案 lessonPlan

- [ ] `internal/domain/teaching.go`：加 `Case` / `CaseLesson`（`Example` / `ExampleLesson` 新名）、`LessonPlan` / `LessonPlanLesson`（`Plan` / `PlanLesson` 新名），并存
- [ ] `internal/handler/example.go`：加 `/courses/{id}/cases`、`/cases/{version}`，与 `/examples` 同存储（表 `ex` / `examples`）
- [ ] `internal/handler/plan.go`：加 `/courses/{id}/lesson-plans`（GET / POST），与 `/plans` 同存储（表 `plan` / `plans`）；`checks` 条数守恒沿用
- [ ] `internal/compose/compose.go`：产物类型双写
- [ ] 出口：新旧路由回读等价、`go test` 过；交用户定版 `provider/v0.3.4`

### provider 0.3.5-alpha.1 — 备课预览别名与弃用标记

- [ ] `internal/handler/plan.go`：提示词预览加备课预览别名（与 `/prompt/{example}/{lessonId}` 等价，路径名实现时定），参数解 `case` 名
- [ ] 旧字段 / 旧路由响应加 `Deprecation` 头与注释说明，行为不变、不删
- [ ] 出口：旧词仍 200 且带弃用头、`go test` 过；交用户定版 `provider/v0.3.5`

### provider 0.4.0-alpha.1 — 收口删旧

- [ ] 删 `Requirement` / `Intent`、`LessonBlueprint`、`Blueprint`、`sceneId` / `targetSceneId`、`criteria`、`Example`、`Plan` 旧类型与旧字段，只留 `goal` / `outline` / `lessonOutline` / `section` / `sectionId` / `targetSectionId` / `rubric` / `rubricIds` / `case` / `lessonPlan`
- [ ] 删旧路由（`/blueprint`、`/scenes`、`/criteria`、`/examples`、`/plans`、`/prompt/...`）与 `Deprecation` 头；旧词调返 404 / 400
- [ ] `cmd/seed` 与 `tests/fixtures/*.json` 换新字段
- [ ] 出口：`go test ./... -count=1 -cover` 过、旧词 404 / 400 回读；交用户定版再进 beta

### provider 0.4.0-beta.1 — 生产数据核对

- [ ] 先备份生产桶；核对 `goal` / `outline` / `points` / `rubricIds` 齐全
- [ ] 回读旧词调 404 / 400
- [ ] 出口：生产回读通过；交用户定版再进 rc（可跳，须用户明示）

### provider 0.4.0-rc.1 — 七端联验

- [ ] studio / lite / cli / site / tests 收口版本同批预发布并回读
- [ ] docs 收口版同批预发布，`myst build --html` 与链接自检过
- [ ] 出口：七端联验通过；交用户拍板七端同批定版

### studio 0.2.1-alpha.1 — 新字段与新路由（双写）

- [ ] `studio/lib/models/studio_models.dart` 加 `Goal` / `Outline` / `Section` / `Rubric` / `Case` / `LessonPlan`
- [ ] `studio/lib/services/course_api.dart` 写走新路由、读新路由回退旧
- [ ] `widgets/{criterion_dialog,lesson_workspace,scene_editor,scene_view,course_scheme_panel}.dart`、`screens/studio_screen.dart` 调用换新
- [ ] 出口：`tests/test_studio.py` 双通、对 provider `0.3.1-alpha.1`–`0.3.4-alpha.1` 回读通过；交用户定版 `studio/v0.2.1`

### studio 0.2.2-alpha.1 — 界面文案换新

- [ ] `lesson_workspace.dart`、`scene_editor.dart`、`scene_view.dart`、`course_scheme_panel.dart`、`studio_screen.dart`、`theme/studio_theme.dart` 文案换新
- [ ] `tests/test_studio.py` 关键字对齐
- [ ] 出口：文案无旧词残留；交用户定版 `studio/v0.2.2`

### studio 0.3.0-alpha.1 — 收口删旧回退

- [ ] `studio/lib/models/studio_models.dart`、`lib/services/course_api.dart`：删旧字段回退与旧模型，只依赖 `goal` / `outline` / `section` / `rubric` / `case` / `lessonPlan`
- [ ] `widgets/`、`screens/` 调用收口；`tests/test_studio.py` 断言收口
- [ ] 出口：Flutter 测试过；交用户定版再进 beta

### studio 0.3.0-beta.1 — 联读新词

- [ ] 对着 `provider/v0.4.0-beta.1` 联读（旧词已 404 / 400），首页 / 课程详情 / 课时工作区回读
- [ ] 出口：回读通过；交用户定版再进 rc

### studio 0.3.0-rc.1 — 随 rc 联验

- [ ] 随 `provider/v0.4.0-rc.1` 七端联验
- [ ] 出口：联验通过；随七端同批定版 `studio/v0.3.0`

### lite 0.2.1-alpha.1 — 读新字段回退旧

- [ ] `src/lite/src/api.ts` 读 `goal` / `rubric` / `section` 并回退旧字段；`App.tsx` 同步
- [ ] 出口：`App.test.tsx` 双通、回读通过；交用户定版 `lite/v0.2.1`

### lite 0.2.2-alpha.1 — 文案换新

- [ ] 课时页文案随新词；`App.test.tsx` 对齐
- [ ] 出口：文案无旧词残留；交用户定版 `lite/v0.2.2`

### lite 0.3.0-alpha.1 — 收口删旧回退

- [ ] `src/lite/src/api.ts`、`App.tsx`：删旧字段回退；`App.test.tsx` 断言收口
- [ ] 出口：测试过；交用户定版再进 beta

### lite 0.3.0-beta.1 — 联读新词

- [ ] 对着 `provider/v0.4.0-beta.1` 联读课程页 / 课时页
- [ ] 出口：回读通过；交用户定版再进 rc

### lite 0.3.0-rc.1 — 随 rc 联验

- [ ] 随 `provider/v0.4.0-rc.1` 七端联验
- [ ] 出口：联验通过；随七端同批定版 `lite/v0.3.0`

### cli 0.3.1-alpha.1 — 新资源名

- [ ] `src/cli/src/main.rs` 加 `section` / `rubric` / `case` / `lesson-plan` 子命令与 `goal` 字段读写（`provider.rs` 端点换新），旧子命令保留
- [ ] 出口：`tests/test_cli.py` 双通；交用户定版 `cli/v0.3.1`

### cli 0.3.2-alpha.1 — 默认输出新词

- [ ] 输出默认新词；`tests/test_cli.py` 对齐
- [ ] 出口：输出无旧词残留；交用户定版 `cli/v0.3.2`

### cli 0.4.0-alpha.1 — 收口删旧资源名

- [ ] `src/cli/src/main.rs`、`provider.rs`：删旧子命令与旧资源名；`tests/test_cli.py` 断言收口
- [ ] 出口：测试过；交用户定版再进 beta

### cli 0.4.0-beta.1 — 联读新词

- [ ] 对着 `provider/v0.4.0-beta.1` 回读命令输出
- [ ] 出口：回读通过；交用户定版再进 rc

### cli 0.4.0-rc.1 — 随 rc 联验

- [ ] 随 `provider/v0.4.0-rc.1` 七端联验
- [ ] 出口：联验通过；随七端同批定版 `cli/v0.4.0`

### site 0.1.5-alpha.1 — 文案换新

- [ ] `src/site/src/data/content.json` 数字卡文案「个场景」→「个环节」、「条验收标准」→「条评分细则」
- [ ] `Anatomy.tsx` 结构图与 ARIA 换新；`App.test.tsx` 对齐
- [ ] 出口：文案无旧词残留；交用户定版 `site/v0.1.5`

### site 0.2.0-alpha.1 — 收口

- [ ] `src/site/src/data/content.json`、`Anatomy.tsx`、`App.test.tsx` 收口（数字按回读不改）
- [ ] 出口：测试过；交用户定版再进 beta

### site 0.2.0-beta.1 — 联读

- [ ] 站点回读结构图与数字卡；出口通过后交用户定版再进 rc

### site 0.2.0-rc.1 — 随 rc 联验

- [ ] 随 `provider/v0.4.0-rc.1` 七端联验；出口通过后随同批定版 `site/v0.2.0`
