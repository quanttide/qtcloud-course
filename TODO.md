# TODO

本仓预发布记录与可直接动手的条目，从 [ROADMAP.md](ROADMAP.md) 分解；正式发布范围、验收与版本规划见 ROADMAP，现状只看 [STATUS.md](STATUS.md)。版本号是建议，由用户拍板；AI 不改版本字段、不打 tag、不部署。

## 批次一：收口在途

- [ ] 主仓 `v0.2.0`：切根 `CHANGELOG.md` 的 `[Unreleased]`（特殊文件整理、规划正本回本仓、provider 课时顺序与上架开关、lite 淘汰成品课件）
- [ ] `tests/v0.2.0`：切 `tests/CHANGELOG.md` 的 `[Unreleased]`；发前复跑 `uv run pytest -v`
- [ ] `docs/v0.2.1`：切 `docs/CHANGELOG.md` 的 `[Unreleased]`（`domain.md` 定案节）；走 [`docs/CONTRIBUTING.md`](docs/CONTRIBUTING.md) 第 8 节的发布闸门与线上回读

## 术语与结构改名预发布（0.4.0 线）

正式发布计划见 ROADMAP「批次二」。patch 阶段每段先 alpha 再定 patch，只增不删、新旧双读双写；破坏只在 `0.4.0` 收口。

### provider 0.3.1-alpha.1 → `provider/v0.3.1` — 目标

- [ ] `Goal` 类型与 `Course.Goal` / `Lesson.Goal` 字段：合并原 `Requirement` + `Intent` 卡片列表
- [ ] 双读双写：读旧 `requirement` / `intent` 汇总为 `goal`；写 `goal` 同步落旧两字段；写旧字段同步落 `goal`
- [ ] 计划组装与缓存键改用 `goal`（旧字段输入等价）
- [ ] 单测 / 集成：双读双写等价，旧字段行为不变
- [ ] 回读 `/courses`、`/lessons`：`goal` 与旧字段并存
- [ ] 定版 `provider/v0.3.1`（用户拍板）

### provider 0.3.2-alpha.1 → `provider/v0.3.2` — 大纲与环节

- [ ] `GET / PUT /courses/{courseId}/outline`，与 `/blueprint` 共存储
- [ ] 课时字段 `outline` 双写 `blueprint`
- [ ] `/lessons/{id}/sections`、`/sections/{id}`，与 `/scenes`、`/scenes/{id}` 共存储
- [ ] `sectionId` / `targetSectionId` 双写 `sceneId` / `targetSceneId`
- [ ] 课时顺序（大纲摊平）不变；旧路径行为不变
- [ ] 单测 / 集成、回读、定版 `provider/v0.3.2`（用户拍板）

### provider 0.3.3-alpha.1 → `provider/v0.3.3` — 评分细则

- [ ] `/rubrics`（课时级 + 环节级 + 全局清单）与 `/criteria` 共存储
- [ ] 实体加 `points`（分值，可空）；空即原达标 / 不达标判定
- [ ] `rubricIds` 双写 `criteria`
- [ ] 单测 / 集成、回读、定版 `provider/v0.3.3`（用户拍板）

### provider 0.3.4-alpha.1 → `provider/v0.3.4` — 案例与教案

- [ ] `/courses/{id}/cases`、`/cases/{version}` 与 `/examples`、`/examples/{version}` 共存储
- [ ] `/courses/{id}/lesson-plans` 与 `/plans` 共存储；条数守恒 `checks` 沿用
- [ ] 单测 / 集成、回读、定版 `provider/v0.3.4`（用户拍板）

### provider 0.3.5-alpha.1 → `provider/v0.3.5` — 备课预览与弃用标记

- [ ] 备课预览别名与 `/prompt/{example}/{lessonId}` 等价（路径名实现时定）
- [ ] 旧词标弃用（注释与 `Deprecation` 响应头），行为不变、不删
- [ ] 单测 / 集成、回读、定版 `provider/v0.3.5`（用户拍板）

### provider 0.4.0-alpha.1 → 0.4.0-beta.1 → 0.4.0-rc.1 → `provider/v0.4.0` — 收口

- [ ] alpha.1：删旧字段（`requirement` / `intent`、`blueprint`、`sceneId` / `targetSceneId`、`criteria`），只留 `goal` / `outline` / `lessonOutline` / `sectionId` / `targetSectionId` / `rubricIds` / `case` / `lessonPlan`
- [ ] alpha.1：删旧路由（`/blueprint`、`/scenes`、`/criteria`、`/examples`、`/plans`、`/prompt/...` 旧形），旧词调返 404 / 400
- [ ] beta.1：生产数据确认新词字段齐全（`goal`、`outline`、`points`、`rubricIds`），旧词调返 404 / 400
- [ ] rc.1：七端收口联验（studio / lite / cli / site / tests / docs 同批预发布）
- [ ] 定版 `provider/v0.4.0`（用户拍板）

### studio 0.2.1 → 0.2.2 → `studio/v0.3.0`

- [ ] `studio/v0.2.1`：随 provider 0.3.1–0.3.4 改用新字段与新路由写（双写）
- [ ] `studio/v0.2.2`：界面文案换新（环节编辑器、环节展示页、评分细则、课程大纲、教案、备课）
- [ ] `studio/v0.3.0`：收口去旧字段回退，随 `provider/v0.4.0` 同批

### lite 0.2.1 → 0.2.2 → `lite/v0.3.0`

- [ ] `lite/v0.2.1`：读新字段，旧字段回退
- [ ] `lite/v0.2.2`：文案换新
- [ ] `lite/v0.3.0`：收口去回退，随 `provider/v0.4.0` 同批

### cli 0.3.1 → 0.3.2 → `cli/v0.4.0`

- [ ] `cli/v0.3.1`：加 `section` / `rubric` / `case` / `lesson-plan` / `goal` 新资源名与字段，旧命令保留
- [ ] `cli/v0.3.2`：默认输出新词
- [ ] `cli/v0.4.0`：收口删旧资源名，随 `provider/v0.4.0` 同批

### site 0.1.5 → 收口

- [ ] `site/v0.1.5`：结构图与数字卡文案换「环节」「评分细则」，随批收口

### tests 0.2.1 → `tests/v0.3.0`

- [ ] `tests/v0.2.1`：加新旧双通断言（旧字段 / 旧路由在 patch 阶段仍 200 且与新词等价）
- [ ] `tests/v0.3.0`：收口断言（旧词 404 / 400），随 `provider/v0.4.0` 同批

### docs 0.2.1 → `docs/v0.3.0`

- [ ] `docs/v0.2.1`：切定案节（批次一）
- [ ] `docs/v0.3.0`：收口时一次性换词（`dev-guide/domain.md`、`dev-guide/ui/`、`api-references/`、`user-guide/`、`intro/`），删 `criterion_id` 旧说法，定案节并入正文；不在 patch 阶段写双轨契约

## 前置（须用户发令）

- [ ] `quanttide-course-toolkit` 共享类型改名，排在 `provider/v0.3.1` 定名前
- [ ] docs OSS 旧对象清理（清桶或部署先清后传），清完回读 404 再回填 `STATUS.md`
- [ ] 查通 CLI 发布链路：`cli/v0.3.0` 的 `build-cli` run `51315718546` failure、`publish-cli` run `51318651102` skipped 与 GitHub Release 存在不一致

## 暂不做

- [ ] qtclass 下游课堂跟随，按它自己的版本线排
- [ ] `quanttide-course-toolkit` typescript / go 包正式发布
