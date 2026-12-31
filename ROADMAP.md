# ROADMAP — qtcloud-course

本仓规划正本（2026-12-30 起；此前指向 provider plan 的规则取消）。正式发布范围与验收写在本文件，预发布拆分见 [TODO.md](TODO.md)，现状只看 [STATUS.md](STATUS.md)，已发布变更看各 scope `CHANGELOG.md`。版本号是建议，由用户拍板；AI 不改版本字段、不打 tag、不部署。

## Scope 索引

| Scope | 目录 | 当前正式版 | 下一正式版（建议） | 预发布（建议） |
| :-- | :-- | :-- | :-- | :-- |
| Provider | `src/provider` | `provider/v0.3.0` | `provider/v0.4.0` | patch 段 `0.3.1-alpha.1` 至 `0.3.5-alpha.1`；收口 `0.4.0-alpha.1 → beta.1 → rc.1` |
| Lite | `src/lite` | `lite/v0.2.0` | `lite/v0.3.0` | `0.2.1-alpha.1`、`0.2.2-alpha.1`；收口 `0.3.0-alpha.1 → beta.1 → rc.1` |
| Site | `src/site` | `site/v0.1.4` | `site/v0.2.0` | `0.1.5-alpha.1`；收口 `0.2.0-alpha.1 → beta.1 → rc.1` |
| Studio | `src/studio` | `studio/v0.2.0` | `studio/v0.3.0` | `0.2.1-alpha.1`、`0.2.2-alpha.1`；收口 `0.3.0-alpha.1 → beta.1 → rc.1` |
| CLI | `src/cli` | `cli/v0.3.0` | `cli/v0.4.0` | `0.3.1-alpha.1`、`0.3.2-alpha.1`；收口 `0.4.0-alpha.1 → beta.1 → rc.1` |
| Docs | `docs/` | `docs/v0.2.0` | `docs/v0.3.0`（先 `docs/v0.2.1`） | 不排预发布，走发布闸门直接发 |
| Tests | `tests/` | `tests/v0.1.0` | `tests/v0.3.0`（先 `tests/v0.2.0`） | 不排预发布 |
| 主仓 | 根 | `v0.1.0` | `v0.2.0` | 不排预发布（主仓不部署；历史只有 `v0.1.0-beta.1`） |

## 批次一：收口在途

### [0.2.0] — 主仓跨端收口（计划）

#### 步骤

- [ ] 切根 `CHANGELOG.md` `[Unreleased]` 出 `[0.2.0] - 日期`；提交推 main 后打 `v0.2.0` tag
- [ ] 回填 `STATUS.md` 主仓（root）行

#### Added

- 新增根 `ROADMAP.md` 规划正本与根 `TODO.md`；特殊文件整理（`AGENTS.md`、`STATUS.md`、`docs/CONTRIBUTING.md`、`tests/CONTRIBUTING.md` 与各 README 指针）

#### Changed

- `provider` 课时顺序取课程蓝图摊平、`provider` / `studio` 上架开关（`online` / `status`）
- `lite` 淘汰成品课件、课时按 ID 落位与上一课 / 下一课导航

#### 验收

- 切根 `CHANGELOG.md` `[Unreleased]` 出 `[0.2.0] - 日期`；提交推 main 后打 `v0.2.0` tag

### [0.2.0] — tests 收口（计划）

#### 步骤

- [ ] 跑 `uv run pytest -v` 全绿
- [ ] 切 `tests/CHANGELOG.md` `[Unreleased]` 出 `[0.2.0] - 日期`；tag `tests/v0.2.0`（无部署线）
- [ ] 回填 `STATUS.md` Tests 行

### [0.2.1] — docs 定案节（计划）

#### 步骤

- [ ] 切 `docs/CHANGELOG.md` `[Unreleased]`（`domain.md`「术语与结构（待改 · 未落地）」节）出 `[0.2.1] - 日期`
- [ ] `cd docs && myst build --html`；`check-doc-links.py docs tests README.md` 过
- [ ] 提交推 main 后推 `docs/v0.2.1` tag；盯 Deploy Docs 逐 job 到 success；线上回读 `/`、`/dev-guide/domain/`
- [ ] 回填 `STATUS.md` Docs 行与 `docs/CHANGELOG.md` 发布证据

## 当前主线：术语与结构改名（0.4.0 线）

定案见软件工程档案里课程云的「术语与结构（待改 · 未落地）」节：需求 + 意图 → 目标；课程蓝图 → 课程大纲；课时蓝图 → 课时大纲；场景 → 环节；验收标准 → 评分细则（带分值）；例子 → 案例；计划 → 教案；组装 → 备课，提示词预览 → 备课预览。

规则：**patch 只增不删**（新旧双读双写、旧词行为不变）；客户端 patch 逐段切到新词并换文案；**minor 才删旧词**，七端同批发。预发布拆分见 [TODO.md](TODO.md)。

## 预发布版本规划（alpha / beta / rc）

预发布版本形态 `<scope>/vX.Y.Z-alpha.N`、`-beta.N`、`-rc.N`，N 从 1 起；预发布版本号与定版由用户拍板，AI 不改版本字段、不打 tag、不部署。预发布只用于验，不写进 `STATUS.md` 现状行，定版后回填。

**阶段规则**

- **兼容 patch**：`alpha.1` 起（验新词、双读双写与旧行为不变）→ 可迭代 `alpha.2`、`alpha.3`… → `beta.1`（生产数据核对、旧行为与回读通过）→ `rc.1`（冻结字段、终验与发布前回读）→ 交用户定版 patch。
- **收口 minor**：`alpha.1`（删旧字段与旧路由、单测全绿）→ `beta.1`（生产数据核对、旧词 404 / 400 回读，先备份）→ `rc.1`（七端收口联验）→ 交用户定版。
- 任一阶段可跳，但须用户明示（旧例 `provider/v0.3.0-beta.1` 跳 rc；`provider/v0.2.5` 走 `alpha.1 / alpha.2 / alpha.3 / beta.1 / rc.1` 再定版）。由 alpha 直接定版不成立。
- **不排预发布**：`docs`（走 [`docs/CONTRIBUTING.md`](docs/CONTRIBUTING.md) 第 8 节发布闸门直接发）、`tests`、主仓（都不单独部署）；其版本随同批收口后定版。

**预发布版本清单（建议，版本号待用户定）**

| Scope | patch 段预发布 | 收口 minor 预发布 |
| :-- | :-- | :-- |
| Provider | `0.3.1`–`0.3.5` 各 `alpha.1` → `beta.1` → `rc.1` | `0.4.0-alpha.1`、`0.4.0-beta.1`、`0.4.0-rc.1` |
| Studio | `0.2.1`、`0.2.2` 各 `alpha.1` → `beta.1` → `rc.1` | `0.3.0-alpha.1`、`0.3.0-beta.1`、`0.3.0-rc.1` |
| Lite | `0.2.1`、`0.2.2` 各 `alpha.1` → `beta.1` → `rc.1` | `0.3.0-alpha.1`、`0.3.0-beta.1`、`0.3.0-rc.1` |
| CLI | `0.3.1`、`0.3.2` 各 `alpha.1` → `beta.1` → `rc.1` | `0.4.0-alpha.1`、`0.4.0-beta.1`、`0.4.0-rc.1` |
| Site | `0.1.5-alpha.1` → `beta.1` → `rc.1` | `0.2.0-alpha.1`、`0.2.0-beta.1`、`0.2.0-rc.1` |
| Docs | 不排 | 不排（收口批次走发布闸门） |
| Tests | 不排 | 不排 |
| 主仓 | 批次一不排 | 不排（跨端收口人读） |

**跨端门禁（后一个只能在前一个定版或退出条件达成后起）**

1. `quanttide-course-toolkit` 共享类型（`Section` / `Rubric` 与字段）先落，或经用户明示与 provider patch 同步
2. provider patch N-alpha.1（验完，定版 patch N 或继续 alpha）→ 客户端 patch N-alpha.1（studio / lite / cli / site 各自）→ 客户端定版 patch N
3. provider 收口 alpha.1（删旧）定版 → 客户端收口 alpha.1（删回退）→ beta.1（联读新词、旧词不可用）→ rc.1（七端 + docs 联验，回读文档站路径）
4. 用户定版七端收口 minor，同批切 CHANGELOG、推 tag、回填 `STATUS.md`

### provider [0.3.1] — 目标 goal（兼容 patch，计划）

#### Added

- [ ] `Goal` 与 `Course.Goal` / `Lesson.Goal`（卡片列表，合并原 `requirement` + `intent`）

#### Changed

- [ ] 课程 / 课时读写走归一化：读旧两字段汇总成 `goal`，写任一侧双向落
- [ ] 组装与缓存键改读 `goal`，提示词文本与旧行为一致

#### 验收

- `go test ./... -count=1` 过；回读 `/courses`、`/lessons` 新旧字段并存

### provider [0.3.2] — 大纲与环节（兼容 patch，计划）

#### Added

- [ ] 课程大纲 `GET / PUT /courses/{courseId}/outline`；课时 `Lesson.Outline`
- [ ] 环节 `/lessons/{id}/sections`、`/sections/{id}`；`sectionId` / `targetSectionId`

#### Changed

- [ ] 与旧 `/blueprint`、`blueprint`、`/scenes`、`sceneId` / `targetSceneId` 同存储、双写

#### Notes

- 课时顺序仍由大纲摊平，`GET /lessons` 分组与顺序不变
- toolkit 共享类型加 `Section` 跨仓，须用户发令

#### 验收

- `go test ./... -count=1` 过；新旧路由回读等价

### provider [0.3.3] — 评分细则（兼容 patch，计划）

#### Added

- [ ] `Rubric`（原 `Criterion`）与 `Points *int`（可空）；`/rubrics` 及课时级 / 环节级路由

#### Changed

- [ ] `RubricIDs` 双写场景 `criteria`；`points` 缺省即原达标 / 不达标判定

#### Notes

- 两级归属（课时级总评、环节级分项）规则不变；toolkit 跨仓须用户发令

#### 验收

- `go test ./... -count=1` 过；新旧路由回读等价

### provider [0.3.4] — 案例与教案（兼容 patch，计划）

#### Added

- [ ] `Case` / `CaseLesson`（原 `Example` / `ExampleLesson`）、`LessonPlan` / `LessonPlanLesson`（原 `Plan` / `PlanLesson`）
- [ ] `/courses/{id}/cases`、`/cases/{version}`、`/courses/{id}/lesson-plans`

#### Changed

- [ ] 与旧 `/examples`、`/plans` 同存储、双写；条数守恒 `checks` 沿用

#### 验收

- `go test ./... -count=1` 过；新旧路由回读等价

### provider [0.3.5] — 备课预览别名与弃用标记（兼容 patch，计划）

#### Added

- [ ] 备课预览别名（与 `/prompt/{example}/{lessonId}` 等价，路径名实现时定）；旧词响应加 `Deprecation` 头

#### Changed

- [ ] 旧字段 / 旧路由标弃用，行为不变、不删

#### 验收

- `go test ./... -count=1` 过；旧词仍 200 且带弃用头

### provider [0.4.0] — 收口破坏（minor，计划）

#### Removed

- [ ] 旧字段与旧类型（`requirement` / `intent`、`blueprint`、`sceneId` / `targetSceneId`、`criteria`、`example`、`plan`）
- [ ] 旧路由（`/blueprint`、`/scenes`、`/criteria`、`/examples`、`/plans`、`/prompt/...`）与 `Deprecation` 头

#### Notes

- `0.4.0-alpha.1` 删旧，旧词调 404 / 400；`0.4.0-beta.1` 生产桶数据核对（先备份）；`0.4.0-rc.1` 七端收口联验；定版由用户拍板

#### 验收

- `go test ./... -count=1` 过；只留 `goal` / `outline` / `lessonOutline` / `section` / `sectionId` / `targetSectionId` / `rubric` / `rubricIds` / `case` / `lessonPlan`；旧词 404 / 400；同批 `studio/v0.3.0`、`lite/v0.3.0`、`site/v0.2.0`、`cli/v0.4.0`、`tests/v0.3.0`、`docs/v0.3.0` 与 `STATUS.md` 回填

### studio [0.2.1] — 新字段与新路由（兼容 patch，计划）

#### Changed

- [ ] `lib/models/studio_models.dart`、`lib/services/course_api.dart` 写走新路由、读新路由回退旧；模型与 `widgets/`、`screens/` 调用换新

#### 验收

- Flutter 测试过；对 `provider 0.3.1–0.3.4` 回读

### studio [0.2.2] — 界面文案换新（兼容 patch，计划）

#### Changed

- [ ] 文案换新：环节编辑器、环节展示页、评分细则、课程大纲、教案、备课；`tests/test_studio.py` 关键字对齐

### studio [0.3.0] — 收口（minor，计划）

#### Removed

- [ ] 旧字段回退读与旧模型；随 `provider/v0.4.0` 同批

#### Notes

- 预发布 `0.3.0-alpha.1` → `0.3.0-beta.1` → `0.3.0-rc.1` → 定版

### lite [0.2.1] — 读新字段回退旧（兼容 patch，计划）

#### Changed

- [ ] `src/lite/src/api.ts` 读 `goal` / `rubric` / `section` 并回退旧；`App.tsx` 同步；`App.test.tsx` 双通断言

### lite [0.2.2] — 文案换新（兼容 patch，计划）

#### Changed

- [ ] 课时页文案随新词

### lite [0.3.0] — 收口（minor，计划）

#### Removed

- [ ] 旧字段回退；随 `provider/v0.4.0` 同批

#### Notes

- 预发布 `0.3.0-alpha.1` → `0.3.0-beta.1` → `0.3.0-rc.1` → 定版

### cli [0.3.1] — 新资源名（兼容 patch，计划）

#### Added

- [ ] `section` / `rubric` / `case` / `lesson-plan` 子命令与 `goal` 字段读写；旧子命令保留

### cli [0.3.2] — 默认输出新词（兼容 patch，计划）

#### Changed

- [ ] 输出默认新词

### cli [0.4.0] — 收口（minor，计划）

#### Removed

- [ ] 旧子命令与旧资源名；随 `provider/v0.4.0` 同批

#### Notes

- 预发布 `0.4.0-alpha.1` → `0.4.0-beta.1` → `0.4.0-rc.1` → 定版

### site [0.1.5] — 文案换新（兼容 patch，计划）

#### Changed

- [ ] `src/site/src/data/content.json` 数字卡文案、`Anatomy.tsx` 结构图与 ARIA 换「环节」「评分细则」；`App.test.tsx` 对齐

### site [0.2.0] — 收口（minor，计划）

#### Notes

- 预发布 `0.2.0-alpha.1` → `0.2.0-beta.1` → `0.2.0-rc.1` → 定版，随 `provider/v0.4.0` 同批

### tests [0.2.1] — 双通断言（计划）

#### Added

- [ ] `tests/test_provider.py` 新旧双通用例（`goal`、`/outline`、`/sections`、`/rubrics`、`/cases`、`/lesson-plans`、备课预览别名）；`test_studio.py`、`test_cli.py` 同步

### tests [0.3.0] — 收口断言（计划）

#### Changed

- [ ] 旧词断言改 404 / 400；随 `provider/v0.4.0` 同批

### docs [0.3.0] — 换词（收口同批，计划）

#### Changed

- [ ] `dev-guide/ui/`、`api-references/`、`user-guide/`、`intro/` 与软件工程档案里的领域口径同步换词
- [ ] Studio 契约页改名 `ui/studio/{criterion,scene-editor,scene-view}.md` → `{rubric,section-editor,section-view}.md`，同轮修 `myst.yml` 与全部入链

#### 验收

- `cd docs && myst build --html`、`check-doc-links.py docs tests README.md` 过；走发布闸门

## 后置

- qtclass 下游课堂跟随，按它自己的版本线排
- `quanttide-course-toolkit` typescript / go 包正式发布

## 已知缺口与前置

- **CLI 发布链路未核实**：`cli/v0.3.0` 的 `build-cli` run `51315718546` failure、`publish-cli` run `51318651102` skipped，但 GitHub Release 存在；`cli/v0.4.0` 前查通
- **docs 旧对象残留**：`/api-references/studio/`、`/api-references/lite/`、`/api-references/site/` 三处旧页仍在 OSS 桶里返 200，清桶或部署先清后传须用户发令，清完回读 404 再回填 STATUS
- **tests 未复跑**：本地 `uv run pytest -v` 未核实；`tests/v0.2.0` 前复跑
- **toolkit 跨仓**：共享类型改名须用户发令，排在 `provider/v0.3.1` 定名前
