# TODO — qtcloud-course

可直接动手的条目，从 [ROADMAP.md](ROADMAP.md) 分解；正式发布范围与验收见 ROADMAP，现状只看 [STATUS.md](STATUS.md)。**版本号一律由用户定；本文件不写具体版本号，只写预发布阶段。**

## 阶段一：收口在途

### 主仓 — 跨端收口（不排预发布）

- [ ] 切根 `CHANGELOG.md` `[Unreleased]` 出正式版本条目（版本号由用户定）；提交推 main 后打 tag
- [ ] 回填 `STATUS.md` 主仓（root）行

### tests — 收口（不排预发布）

- [ ] 跑 `uv run pytest -v` 全绿
- [ ] 切 `tests/CHANGELOG.md` `[Unreleased]` 出正式版本条目；tag `tests/v<用户定>`（无部署线）
- [ ] 回填 `STATUS.md` Tests 行

### docs — 定案节（不排预发布）

- [ ] 切 `docs/CHANGELOG.md` `[Unreleased]`（`domain.md` 定案节）出正式版本条目
- [ ] `cd docs && myst build --html`；`check-doc-links.py docs tests README.md` 过
- [ ] 提交推 main 后推 `docs/v<用户定>` tag；盯 Deploy Docs 逐 job 到 success；线上回读 `/`、`/dev-guide/domain/`
- [ ] 回填 `STATUS.md` Docs 行与 `docs/CHANGELOG.md` 发布证据

## 术语与结构改名预发布（收口 minor 线）

patch 段每段先 alpha 再定 patch；收口 minor 走 alpha → beta → rc；只增不删、新旧双读双写。版本号由用户定。

### provider patch 1-alpha — 目标 goal

- [ ] `internal/domain/teaching.go`：加 `Goal`（卡片列表，与 `Requirement`/`Intent` 同形）；旧类型留到收口
- [ ] `internal/domain/course.go`：`Course.Goal`、`Lesson.Goal`（`json:"goal,omitempty"`）；旧 `Requirement`/`Intent` 注释标 deprecated
- [ ] 归一化函数：读时旧两字段汇总成 `goal`（课程 `requirement.cards` + `intent.cards`，课时两张 Card 合一）；写 `goal` 同步落旧两字段，写旧字段汇总落 `goal`
- [ ] `internal/handler/course.go`、`lesson.go`：读写走归一化；ETag 表快照口径不变
- [ ] `internal/compose/compose.go`：`Prompt` / `Compose` 读 `lesson.Goal`，提示词文本与旧行为一致；缓存键按 `goal` 算
- [ ] `internal/store`：`courses` / `lessons` 快照落 `goal`；`cmd/seed` 与 `tests/fixtures/*.json` 同步
- [ ] 测试：`domain_test.go`、`handler_test.go`、`compose_test.go` 加双读双写等价断言；`go test ./... -count=1 -cover` 过
- [ ] 回读 `/courses`、`/lessons` 新旧字段并存 → 交用户定版

### provider patch 2-alpha — 大纲 outline 与环节 section

- [ ] `internal/domain/course.go`：`Lesson.Outline`（`json:"outline"`）与旧 `Blueprint` 双写；`Blueprint` 实体改名 `Outline` 并存（主键仍 `courseId`）
- [ ] `internal/handler/blueprint.go`：加 `GET / PUT /courses/{courseId}/outline`，与 `/blueprint` 同 `BlueprintStore`
- [ ] toolkit 共享类型加 `Section`（`Scene` 新名，`SectionID` / `TargetSectionID`）——跨仓，须用户发令
- [ ] `internal/domain`：`Section` 别名与 `Scene` 并存；`sectionId` / `targetSectionId` 双写 `sceneId` / `targetSceneId`
- [ ] `internal/handler/scene.go`：加 `/lessons/{id}/sections`、`/sections/{id}`，与 `/scenes` 同存储
- [ ] 课时顺序仍由大纲摊平（`GET /lessons` 分组与顺序不变），加断言
- [ ] 测试、回读新旧路由等价 → 交用户定版

### provider patch 3-alpha — 评分细则 rubric

- [ ] toolkit 共享类型加 `Rubric`（`Criterion` 新名）+ `Points *int`（可空，空即原达标 / 不达标判定）——跨仓，须用户发令
- [ ] `internal/domain`：`Rubric` 别名与 `Criterion` 并存；`RubricIDs` 双写场景 `criteria`
- [ ] `internal/handler/criterion.go`：加 `/rubrics`、`/rubrics/{id}`、`/lessons/{id}/rubrics`、`/sections/{id}/rubrics`，与旧 `/criteria` 子路由同存储（表 `cri` / `criteria` 复用）
- [ ] 写入校验：`points` 缺省保留；课时级（无 `sceneId` / `sectionId`）与环节级归属规则不变
- [ ] 测试、回读 → 交用户定版

### provider patch 4-alpha — 案例 case 与教案 lessonPlan

- [ ] `internal/domain/teaching.go`：加 `Case` / `CaseLesson`（`Example` / `ExampleLesson` 新名）、`LessonPlan` / `LessonPlanLesson`（`Plan` / `PlanLesson` 新名），并存
- [ ] `internal/handler/example.go`：加 `/courses/{id}/cases`、`/cases/{version}`，与 `/examples` 同存储（表 `ex` / `examples`）
- [ ] `internal/handler/plan.go`：加 `/courses/{id}/lesson-plans`（GET / POST），与 `/plans` 同存储（表 `plan` / `plans`）；`checks` 条数守恒沿用
- [ ] `internal/compose/compose.go`：产物类型双写
- [ ] 测试、回读 → 交用户定版

### provider patch 5-alpha — 备课预览别名与弃用标记

- [ ] `internal/handler/plan.go`：提示词预览加备课预览别名（与 `/prompt/{example}/{lessonId}` 等价，路径名实现时定），参数解 `case` 名
- [ ] 旧字段 / 旧路由响应加 `Deprecation` 头与注释说明，行为不变、不删
- [ ] 测试、回读 → 交用户定版

### provider 收口-alpha — 删旧

- [ ] 删 `Requirement` / `Intent`、`LessonBlueprint`、`Blueprint`、`sceneId` / `targetSceneId`、`criteria`、`Example`、`Plan` 旧类型与旧字段，只留 `goal` / `outline` / `lessonOutline` / `section` / `sectionId` / `targetSectionId` / `rubric` / `rubricIds` / `case` / `lessonPlan`
- [ ] 删旧路由（`/blueprint`、`/scenes`、`/criteria`、`/examples`、`/plans`、`/prompt/...`）与 `Deprecation` 头；旧词调返 404 / 400
- [ ] `cmd/seed` 与 `tests/fixtures/*.json` 换新字段
- [ ] `go test ./... -count=1 -cover` 过

### provider 收口-beta — 生产数据核对

- [ ] 先备份生产桶；核对 `goal` / `outline` / `points` / `rubricIds` 齐全
- [ ] 回读旧词调 404 / 400

### provider 收口-rc — 七端收口联验

- [ ] studio / lite / cli / site / tests 同批预发布并回读
- [ ] docs 同批预发布，`myst build --html` 与链接自检过
- [ ] 回填 `STATUS.md`，定版交用户拍板

### studio patch 1-alpha — 新字段与新路由（双写）

- [ ] `studio/lib/models/studio_models.dart` 加 `Goal` / `Outline` / `Section` / `Rubric` / `Case` / `LessonPlan`
- [ ] `studio/lib/services/course_api.dart` 写走新路由、读新路由回退旧
- [ ] `widgets/{criterion_dialog,lesson_workspace,scene_editor,scene_view,course_scheme_panel}.dart`、`screens/studio_screen.dart` 调用换新
- [ ] `tests/test_studio.py` 双通；交用户定版

### studio patch 2-alpha — 界面文案换新

- [ ] `lesson_workspace.dart`、`scene_editor.dart`、`scene_view.dart`、`course_scheme_panel.dart`、`studio_screen.dart`、`theme/studio_theme.dart` 文案换新
- [ ] `tests/test_studio.py` 关键字对齐；交用户定版

### studio 收口-alpha — 删旧回退

- [ ] `studio/lib/models/studio_models.dart`、`lib/services/course_api.dart`：删旧字段回退与旧模型，只依赖 `goal` / `outline` / `section` / `rubric` / `case` / `lessonPlan`
- [ ] `widgets/`、`screens/` 调用收口；`tests/test_studio.py` 断言收口

### lite patch 1-alpha — 读新字段回退旧

- [ ] `src/lite/src/api.ts` 读 `goal` / `rubric` / `section` 并回退旧字段；`App.tsx` 同步
- [ ] `App.test.tsx` 双通断言；交用户定版

### lite patch 2-alpha — 文案换新

- [ ] 课时页文案随新词；`App.test.tsx` 对齐；交用户定版

### lite 收口-alpha — 删旧回退

- [ ] `src/lite/src/api.ts`、`App.tsx`：删旧字段回退；`App.test.tsx` 断言收口

### cli patch 1-alpha — 新资源名

- [ ] `src/cli/src/main.rs` 加 `section` / `rubric` / `case` / `lesson-plan` 子命令与 `goal` 字段读写（`provider.rs` 端点换新），旧子命令保留
- [ ] `tests/test_cli.py` 双通；交用户定版

### cli patch 2-alpha — 默认输出新词

- [ ] 输出默认新词；`tests/test_cli.py` 对齐；交用户定版

### cli 收口-alpha — 删旧资源名

- [ ] `src/cli/src/main.rs`、`provider.rs`：删旧子命令与旧资源名；`tests/test_cli.py` 断言收口

### site patch 1-alpha — 文案换新

- [ ] `src/site/src/data/content.json` 数字卡文案「个场景」→「个环节」、「条验收标准」→「条评分细则」
- [ ] `Anatomy.tsx` 结构图与 ARIA 换新；`App.test.tsx` 对齐；交用户定版

### site 收口-alpha — 收口

- [ ] `src/site/src/data/content.json`、`Anatomy.tsx`、`App.test.tsx` 收口（数字按回读不改）

### tests — 双通断言（不排预发布）

- [ ] `tests/test_provider.py` 加新旧双通用例（`goal` 等价 `requirement`/`intent`、`/outline`、`/sections`、`/rubrics`、`/cases`、`/lesson-plans`、备课预览别名）
- [ ] `test_studio.py`、`test_cli.py` 同步；`uv run pytest -v` 过；tag `tests/v<用户定>`

### tests — 收口断言（不排预发布）

- [ ] 旧词断言改为 404 / 400；`uv run pytest -v` 过；随 provider 收口同批 tag `tests/v<用户定>`

### docs 收口版 — 换词（不排预发布）

- [ ] `dev-guide/domain.md` 并入定案节并删「学习云完成记录 `criterion_id`」句；`dev-guide/ui/*`、`api-references/*`、`user-guide/*`、`intro/*` 换词
- [ ] Studio 契约页改名 `ui/studio/{criterion,scene-editor,scene-view}.md` → `{rubric,section-editor,section-view}.md`，同轮修 `myst.yml` 与全部入链
- [ ] `docs/CHANGELOG.md` 记一笔；`myst build --html`、`check-doc-links.py docs tests README.md` 过；随收口批次走发布闸门发 `docs/v<用户定>`

## 前置（须用户发令）

- [ ] `quanttide-course-toolkit` 共享类型改名（`Scene` → `Section`、`Criterion` → `Rubric` 及字段），排在 provider patch 1 定版前
- [ ] docs OSS 旧对象清理（`/api-references/studio/`、`/api-references/lite/`、`/api-references/site/`）：清桶或部署先清后传 → 回读 404 → 回填 `STATUS.md`
- [ ] 查通 CLI 发布链路：`cli/v0.3.0` 的 `build-cli` run `51315718546` failure、`publish-cli` run `51318651102` skipped 与 GitHub Release 存在不一致

## 暂不做

- [ ] qtclass 下游课堂跟随，按它自己的版本线排
- [ ] `quanttide-course-toolkit` typescript / go 包正式发布
