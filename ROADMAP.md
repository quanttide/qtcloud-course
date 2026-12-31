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

按 0.x 惯例破坏性变更进 minor，七端同批发，避免新旧词并存：

- [ ] `provider/v0.4.0`：领域模型改名与字段调整（`requirement` + `intent` → `goal`、`outline`、`lessonOutline`、`section`、`rubric`、`case`、`lessonPlan`）；可先 `provider/v0.4.0-alpha.N` 在实验室验；`quanttide-course-toolkit` 共享类型跨仓改动须用户发令，排在本批定名前
- [ ] `studio/v0.3.0`、`lite/v0.3.0`、`site/v0.2.0`、`cli/v0.4.0`、`tests/v0.3.0`：字段、界面文案（「场景编辑器」「场景展示页」→「环节编辑器」「环节展示页」）、CLI 资源名与测试断言跟随
- [ ] `docs/v0.3.0`：`dev-guide/domain.md`、`dev-guide/ui/`、`api-references/`、`user-guide/`、`intro/` 换词，删掉「学习云完成记录 `criterion_id`」旧说法；定案节并入正文
- [ ] 发布后回填 `STATUS.md`

## 后置（不排进这两批）

- qtclass 下游课堂跟随学年与内容口径，按它自己的版本线排
- `quanttide-course-toolkit` 的 typescript / go 包正式发布，等课程云与课堂稳定后再定

## 已知缺口与前置

- **CLI 发布链路未核实**：`cli/v0.3.0` 的 `build-cli` run `51315718546` failure、`publish-cli` run `51318651102` skipped，但 GitHub Release 存在；`cli/v0.4.0` 之前先查通
- **docs 旧对象残留**：`/api-references/studio/`、`/api-references/lite/`、`/api-references/site/` 三处旧页仍在 OSS 桶里返 200，清桶或改部署流程先清后传须用户发令，清完回读 404 再回填 STATUS
- **tests 未复跑**：本地 `uv run pytest -v` 未核实；`tests/v0.2.0` 发布前复跑
- **改名前置**：`quanttide-course-toolkit` 共享类型跨仓，须用户发令
