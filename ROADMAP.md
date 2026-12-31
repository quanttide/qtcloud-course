# ROADMAP

本仓规划正本（2026-12-30 起；此前指向 provider plan 的规则取消）。现状事实只看 [STATUS.md](STATUS.md)，已发布变更看各 scope `CHANGELOG.md`。下文版本号是建议，由用户拍板；AI 不改版本字段、不打 tag、不部署。

## Scope 索引

| Scope | 目录 | 当前版本 | 下一版（建议） | 在途（CHANGELOG `[Unreleased]`） |
| :-- | :-- | :-- | :-- | :-- |
| Provider | `src/provider` | `provider/v0.3.0` | `provider/v0.4.0` | 无（改名词表见批次二） |
| Lite | `src/lite` | `lite/v0.2.0` | `lite/v0.3.0` | 无 |
| Site | `src/site` | `site/v0.1.4` | `site/v0.2.0` | 无 |
| Studio | `src/studio` | `studio/v0.2.0` | `studio/v0.3.0` | 无 |
| CLI | `src/cli` | `cli/v0.3.0` | `cli/v0.4.0` | 无 |
| Docs | `docs/` | `docs/v0.2.0` | `docs/v0.2.1` / `docs/v0.3.0` | 定案节（domain.md「术语与结构（待改 · 未落地）」） |
| Tests | `tests/` | `tests/v0.1.0` | `tests/v0.2.0` | CONTRIBUTING / README、GUI 端到端测试改造 |
| 主仓 | 根 | `v0.1.0` | `v0.2.0` | 跨端收口：特殊文件整理、ROADMAP 规则、课时顺序与上架开关、lite 淘汰成品课件 |

## 批次一：收口在途（不涉破坏性，先发清账）

- 主仓 `v0.2.0`：切根 `CHANGELOG.md` 的 `[Unreleased]`（特殊文件整理、规划正本回本仓、provider 课时顺序取课程大纲雏形与上架开关、lite 淘汰成品课件）
- Tests `tests/v0.2.0`：切 `tests/CHANGELOG.md` 的 `[Unreleased]`；发前复跑 `uv run pytest -v`（本机未复跑，结论未核实）
- Docs `docs/v0.2.1`：切 `docs/CHANGELOG.md` 的 `[Unreleased]`（`domain.md` 定案节）；走 [`docs/CONTRIBUTING.md`](docs/CONTRIBUTING.md) 第 8 节的发布闸门与线上回读

## 批次二：术语与结构改名（主线，破坏性）

定案见 [docs/dev-guide/domain.md](docs/dev-guide/domain.md) 的「术语与结构（待改 · 未落地）」节：需求 + 意图 → 目标；课程蓝图 → 课程大纲；课时蓝图 → 课时大纲；场景 → 环节；验收标准 → 评分细则（带分值）；例子 → 案例；计划 → 教案；组装 → 备课，提示词预览 → 备课预览。

做法是 patch 渐进、minor 收口：**patch 只增不删**（新词先上，新旧双读双写，旧词行为不变）；**客户端 patch 逐步切到新词并换文案**；**minor 那版才删旧词**，七端同批发。按 0.x 惯例，破坏只落在 minor。

### Provider patch 路径（建议版本，待用户拍板）

| 版本（建议） | 上什么新词 | 兼容做法 |
| :-- | :-- | :-- |
| `provider/v0.3.1` | 目标：`goal`（合并原 `requirement` + `intent` 的卡片列表） | `goal` 与旧两字段双读双写；读旧字段汇总成 `goal`，写旧字段同步落 `goal` |
| `provider/v0.3.2` | 大纲 + 环节：`/courses/{id}/outline`、课时 `outline`、`/lessons/{id}/sections`、`/sections/{id}`、`sectionId` / `targetSectionId` | 与旧 `/blueprint`、`blueprint` 字段、`/scenes`、`sceneId` / `targetSceneId` 同存储、互为准 |
| `provider/v0.3.3` | 评分细则：`/rubrics`（含课时级与环节级）、实体加 `points`（分值，可空）、`rubricIds` | 与旧 `/criteria`、`criteria` 同存储；`points` 缺省即原到达/不达标判定 |
| `provider/v0.3.4` | 案例 + 教案：`/courses/{id}/cases`（含 `{version}`）、`/courses/{id}/lesson-plans` | 与旧 `/examples`、`/plans` 同存储 |
| `provider/v0.3.5` | 备课与备课预览：`/prompt/...` 的备课预览别名；旧词标弃用（注释 / `Deprecation` 响应头） | 旧词仍在、行为不变；只声明弃用，不删 |
| `provider/v0.4.0` | 收口 | 删旧字段、旧路由、旧别名，只剩新词；旧词调用 404 / 400 |

### 客户端 patch 路径（建议版本，待用户拍板）

**Studio** `studio/v0.2.1`（随 provider 0.3.1–0.3.4 改用新字段与新路由写，双写）→ `studio/v0.2.2`（界面文案换新：「环节编辑器」「环节展示页」「评分细则」「课程大纲」「教案」「备课」）→ `studio/v0.3.0`（收口：去掉旧字段回退，只依赖新词）。

**Lite** `lite/v0.2.1`（读新字段，旧字段回退）→ `lite/v0.2.2`（文案换新）→ `lite/v0.3.0`（收口去回退）。

**CLI** `cli/v0.3.1`（加 `section` / `rubric` / `case` / `lesson-plan` / `goal` 新资源名与字段，旧命令保留）→ `cli/v0.3.2`（默认输出新词）→ `cli/v0.4.0`（收口删旧资源名）。

**Site** `site/v0.1.5`（结构图与数字卡文案换「环节」「评分细则」）→ 随批收口。

**Tests** `tests/v0.2.1`（加新旧双通断言：旧字段/旧路由在 patch 阶段仍 200 且与新词等价）→ `tests/v0.3.0`（收口断言：旧词 404 / 400）。

**Docs** `docs/v0.2.1`（批次一的定案节）→ `docs/v0.3.0`（收口时一次性换词：`dev-guide/domain.md`、`dev-guide/ui/`、`api-references/`、`user-guide/`、`intro/`，删 `criterion_id` 旧说法，定案节并入正文；不在 patch 阶段写双轨契约）。

### 每步验收

- 每个 provider patch 发完回读：新字段/新路由可用，旧字段/旧路由行为不变（双通断言由 `tests/v0.2.1` 起守）
- `provider/v0.4.0` 收口同批：`studio/v0.3.0`、`lite/v0.3.0`、`cli/v0.4.0`、`tests/v0.3.0`、`docs/v0.3.0`，并回填 `STATUS.md`
- `quanttide-course-toolkit` 共享类型跨仓改动须用户发令，排在 `provider/v0.3.1` 定名前

## 后置（不排进这两批）

- qtclass 下游课堂跟随学年与内容口径，按它自己的版本线排
- `quanttide-course-toolkit` 的 typescript / go 包正式发布，等课程云与课堂稳定后再定

## 已知缺口与前置

- **CLI 发布链路未核实**：`cli/v0.3.0` 的 `build-cli` run `51315718546` failure、`publish-cli` run `51318651102` skipped，但 GitHub Release 存在；`cli/v0.4.0` 之前先查通
- **docs 旧对象残留**：`/api-references/studio/`、`/api-references/lite/`、`/api-references/site/` 三处旧页仍在 OSS 桶里返 200，清桶或改部署流程先清后传须用户发令，清完回读 404 再回填 STATUS
- **tests 未复跑**：本地 `uv run pytest -v` 未核实；`tests/v0.2.0` 发布前复跑
- **改名前置**：`quanttide-course-toolkit` 共享类型跨仓，须用户发令
