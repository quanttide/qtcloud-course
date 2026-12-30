# qtcloud-course 状态报告

> 更新日期：2026-12-30
> 仓库：quanttide/qtcloud-course
> 最新提交：见 `git log -1`
> 版本记录：`CHANGELOG.md`、`src/provider/CHANGELOG.md`、`src/lite/CHANGELOG.md`、`src/site/CHANGELOG.md`、`src/studio/CHANGELOG.md`、`src/cli/CHANGELOG.md`、`docs/CHANGELOG.md`、`tests/CHANGELOG.md`
> 本文件只写当前可核实事实。规划正本在 provider plan（scope：root / lite / cli / studio / provider / site，见根 [CHANGELOG.md](CHANGELOG.md) 的迁移条目），AI 维护规则见 [AGENTS.md](AGENTS.md)。

## Scope 状态

| Scope | 当前版本 | tag 与证据 | 最近发布 / 回读 |
| :-- | :-- | :-- | :-- |
| Provider (`src/provider`) | `v0.3.0` | tag `provider/v0.3.0`（2026-12-23）；`src/provider/version.go` = `0.3.0`；`src/provider/CHANGELOG.md` 最新 `[0.3.0] - 2026-12-23` | Deploy Provider run `51315500998` success（2026-12-23）；2026-12-30 公开回读 `GET https://api.quanttide.com/qtcloud-course/courses` HTTP 200（18 门）、`/lessons` HTTP 200（91 条） |
| Lite (`src/lite`) | `v0.2.0` | tag `lite/v0.2.0`（2026-12-23）；`src/lite/package.json` = `0.2.0`；`src/lite/CHANGELOG.md` 最新 `[0.2.0] - 2026-12-23` | Deploy Lite run `51315662446` success（2026-12-23）；2026-12-30 回读 `https://lite.course.cloud.quanttide.com/` HTTP 200 |
| Site (`src/site`) | `v0.1.4` | tag `site/v0.1.4`（2026-12-15）；`src/site/package.json` = `0.1.4`；`src/site/CHANGELOG.md` 最新 `[0.1.4] - 2026-12-15` | Deploy Site run `49562663795` success（2026-12-15）；2026-12-30 回读 `https://course.cloud.quanttide.com/` HTTP 200 |
| Studio (`src/studio`) | `v0.2.0` | tag `studio/v0.2.0`（2026-12-23）；`src/studio/pubspec.yaml` `version: 0.2.0`；`src/studio/CHANGELOG.md` 最新 `[0.2.0] - 2026-12-23` | Deploy Studio run `51315689706` success（2026-12-23）；2026-12-30 回读 `https://studio.course.cloud.quanttide.com/version.json` HTTP 200 且 `version` = `0.2.0`，首页 HTTP 200 |
| CLI (`src/cli`) | `v0.3.0` | tag `cli/v0.3.0`（2026-12-23）；`src/cli/Cargo.toml` = `0.3.0`；`src/cli/CHANGELOG.md` 最新 `[0.3.0] - 2026-12-23`；GitHub Release `cli/v0.3.0`（2026-12-23） | 无部署流水线，tag + Release 即发布；2026-12-23 `build-cli` run `51315718546` failure、`publish-cli` run `51318651102` skipped（见已知缺口） |
| Docs (`docs/`) | `docs/v0.1.3`（文档站线） | tag `docs/v0.1.3`（2026-12-16）；`docs/CHANGELOG.md` 最新已发条目 `[0.1.3] - 2026-12-16`，另有未发版 `[Unreleased]` 条目 | Deploy Docs run `49588164468` success（2026-12-15 UTC / 12-16 CST）；2026-12-30 回读首页 HTTP 200，`/api-references/provider/`、`/api-references/cli/`、`/api-references/studio/`、`/user-guide/lite/`、`/user-guide/studio/` 均 200，`/dev-guide/studio/` 404（见已知缺口） |
| Tests (`tests/`) | `v0.1.0` | tag `tests/v0.1.0`（2026-12-15）；版本在根 `pyproject.toml`（项目名 `qtcloud-course`，`version = "0.1.0"`）；`tests/CHANGELOG.md` 最新已发条目 `[0.1.0] - 2026-12-15`，另有未发版 `[Unreleased]` 条目 | tests 无部署流水线，tag + Release 即发布；本次未复跑 `uv run pytest -v`，本地用例结果未核实 |
| 主仓（root） | `v0.1.0` | tag `v0.1.0`（2026-12-15）；根 `pyproject.toml` = `0.1.0`；根 `CHANGELOG.md` 最新已发条目 `[0.1.0] - 2026-12-15`，另有 `[Unreleased]` 跨端收口条目 | 主仓不单独部署 |

## 规划正本

- 本地 `ROADMAP.md`、`src/{lite,cli,studio,provider,site}/ROADMAP.md` 与 `src/{studio,provider}/TODO.md` 已于提交 `2d13ca1`（2026-12-27）删除，规划正本在 provider plan；根 `CHANGELOG.md` 该条列出的已迁 scope 为 root / lite / cli / studio / provider / site。
- 本次未读到 provider plan 的条目：本机有 `qtcloud-devops` CLI `0.12.0-alpha.4`，其 `plan` 子命令只有 status / clean / audit / doctor / todo-from-audit / roadmap-from-audit，没有读取 provider plan 的命令；`~/.config/quanttide/credentials.json` 只有 `https://api.quanttide.com/qtcloud-auth` 一项；只读探测 `GET https://api.quanttide.com/qtcloud-devops/repos/qtcloud-course/scopes/root/roadmap` 回 HTTP 401 `缺少访问令牌`、`/scopes/root/plans` 回 HTTP 504。本文件不转述任何规划条目与版本计划。
- `docs` 与 `tests` 未出现在迁移条目里，它们的规划正本是否在 provider plan 未核实。

## 线上数据事实（2026-12-30 回读）

- `GET https://api.quanttide.com/qtcloud-course/courses` → HTTP 200，18 门课程；按 `level` 分布：大一 6、大二 2、大三 5、大四 2、研一 3；`online=true` 11 门、`online=false` 7 门。
- 三门已上架研究生课：高级计量经济学 / 高级宏观经济学 / 高级微观经济学（均 `level: 研一`、`online: true`）；`advanced-econometrics` 在 `/lessons` 中有 17 条课时。
- `GET https://api.quanttide.com/qtcloud-course/lessons` → HTTP 200，91 条课时；`status` 分布：`published` 71、`draft` 20。
- `GET https://lite.course.cloud.quanttide.com/` → HTTP 200；`https://studio.course.cloud.quanttide.com/version.json` → HTTP 200，内容 `{"app_name":"qtcloud_course_studio","version":"0.2.0","package_name":"qtcloud_course_studio"}`；`https://course.cloud.quanttide.com/` → HTTP 200；`https://docs.course.cloud.quanttide.com/` → HTTP 200。

## 已知缺口

- **CLI 流水线与 Release 不一致**：`cli/v0.3.0` 分支上的 `build-cli` run `51315718546` conclusion failure，`main` 上的 `publish-cli` run `51318651102` conclusion skipped（均为 2026-12-23），但 GitHub Release `cli/v0.3.0` 已存在（2026-12-23）。CLI 二进制产物是否完整发布未核实。
- **docs 站缺 dev-guide 页面**：2026-12-30 回读 `/dev-guide/` 与 `/dev-guide/studio/` 均 404；`docs/dev-guide/studio.md` 与 `docs/CHANGELOG.md` 的 `[Unreleased]` 条目尚未随 `docs/*` tag 发布，线上最新为 `docs/v0.1.3`。
- **lessons 中有未挂课课程**：`/lessons` 的 12 条课时（`courseId` 为 `cour-1` / `cour-2` / `cour-3`，各 4 条）在 `/courses` 的 18 门课里查不到对应课程；`advanced-macroeconomics`（`online=true`）在 `/lessons` 中 0 条课时（2026-12-30 回读）。
- **未发版改动**：`docs/CHANGELOG.md` 与 `tests/CHANGELOG.md` 的 `[Unreleased]` 有未发版条目，根 `CHANGELOG.md` 的 `[Unreleased]` 有跨端收口条目，`src/{lite,studio,cli}/CHANGELOG.md` 的 `[Unreleased]` 为空段（`src/{provider,site}/CHANGELOG.md` 无 `Unreleased` 段）；以上均尚未进入新的 tag。
