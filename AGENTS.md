# AGENTS.md - qtcloud-course

本文给 AI / agent 定**特殊文件的维护规则**；产品与工程固定规则见 [CONTRIBUTING.md](CONTRIBUTING.md)，当前状态见 [STATUS.md](STATUS.md)。

## 特殊文件的职责

| 文件 | 只写什么 | 不写什么 |
| :-- | :-- | :-- |
| `STATUS.md` | 已核实的当前事实：各 scope 当前版本、`git tag` 与版本源文件证据、公开回读结果、已知缺口 | 未来计划、尚未验证的结论、方案 |
| `README.md` | 项目定位、仓库结构、技术栈与存储、入口与文档导航 | 状态细节、任务清单 |
| `AGENTS.md` | AI 维护特殊文件的规则 | 产品规划、项目现状 |
| `CONTRIBUTING.md` | 长期适用的测试分层、发布流程、文档分工与各 scope 版本线规则 | 当前状态、版本计划、逐任务清单 |
| `ROADMAP.md`（根） | 本仓规划正本：版本规划与验收 | 当前状态、版本号 |
| `TODO.md`（根） | 本仓预发布版本规划与可动手条目（由 ROADMAP 分解） | 现状事实、正式发布范围 |
| `CHANGELOG.md`（根） | 跨端收口与主仓版本记录 | 未来计划 |
| `src/<端>/CHANGELOG.md`（provider / lite / site / studio / cli） | 各端已发布版本的变更历史与发布证据 | 未来计划 |
| `docs/CHANGELOG.md`、`tests/CHANGELOG.md` | docs / tests 两个支撑 scope 的变更历史与发布证据 | 未来计划 |
| `docs/README.md`、`tests/README.md` | 本 scope 的分区索引、目录与入口 | 状态细节 |
| `docs/CONTRIBUTING.md`、`tests/CONTRIBUTING.md` | 本 scope 长期适用的文档 / 验收维护规则 | 当前状态、版本计划 |
| `src/<端>/README.md`（provider / lite / site / studio / cli） | 该端技术栈、用法、结构与文档规划导航 | 状态细节、任务清单 |

**本仓规划正本为根 [ROADMAP.md](ROADMAP.md)**（2026-12-30 起；此前指向 provider plan 的规则取消）。各 scope 不单设 `ROADMAP.md` / `TODO.md`。历史：本地 `ROADMAP.md` 与各 scope 同名文件曾于 2026-12-27 按迁移条目移除，见根 [CHANGELOG.md](CHANGELOG.md)。

所有 scope（`src/provider`、`src/lite`、`src/site`、`src/studio`、`src/cli`、`docs`、`tests`）的现状统一写在根 [STATUS.md](STATUS.md)，不按 scope 拆 STATUS 文件。

## 写作与更新规则

1. **先分类，再落笔**：`docs/`、`tests/`、`src/<端>` 是与根并列的独立 scope，各自维护 README / CHANGELOG（docs 与 tests 另各有 CONTRIBUTING），规则相同。当前已发生且可核实的事实 → `STATUS.md`；规划 → 根 `ROADMAP.md`；长期规则 → `CONTRIBUTING`；已发布变更 → 本 scope 的 `CHANGELOG.md`；导航 → `README.md`。同一件事只写一处，其他文件只链接。
2. **STATUS 只写有证据的事实**：每条当前事实写日期与证据（版本源文件、tag、GitHub Actions run、公开接口/站点回读）。没核实的不写，计划不冒充现状；拿不到的证据写「未核实」，不编数字、不编部署 run。
3. **规划落在根 `ROADMAP.md`**：README / CONTRIBUTING / STATUS 只用一句指针说明规划正本在哪，不抄条目、不写建议版本号；版本号由用户拍板。
4. **维护顺序**：发布、部署或回读后，同轮更新本 scope `CHANGELOG.md`（历史）→ 回填 `STATUS.md`（当前版本、run、回读）。只改文档导航时不碰 STATUS 里的当前事实，除非事实本身变了。规则变化先改 `CONTRIBUTING`（或各 scope 的 `CONTRIBUTING` / 本文件），其他文件只留链接。
5. **冲突处理**：当前事实以 `STATUS.md` 为准，长期规则以 `CONTRIBUTING.md` 及其 scope 版为准，已发布事实以各 `CHANGELOG.md` 为准，规划以根 `ROADMAP.md` 为准。发现互相矛盾先修 STATUS 或拆清事实与计划，不要把错误照抄到另一份。
6. **读后再改**：改 `STATUS.md` / `AGENTS.md` / `CONTRIBUTING.md` / 各 `README.md` 前先读目标文件与 `CONTRIBUTING.md`，不以旧对话摘要代替磁盘现状；版本、tag 与线上事实以磁盘、`git tag` 和实际回读为准。
7. **不改写历史**：已发布的 CHANGELOG 条目与历史报告不重写；需要更正时写新的更正条目。
8. **不越发布闸门**：AI 不自行改版本字段（`version.go`、`package.json`、`pubspec.yaml`、`Cargo.toml`、`pyproject.toml`）、不打 tag、不做部署；版本号与正式发布由用户拍板。父仓 / 根仓子模块指针也不由 AI 自动改动。
9. **特殊文件的改动只在本仓 main 收口**：默认只提交并推送 `qtcloud-course` 自身；跨仓指针改动须用户发令。
10. **文档不写跨仓相对链接**：指向仓根文件（STATUS、CONTRIBUTING 等）的链接在 docs 站里用 GitHub 绝对地址，仓内互链用相对路径并保证目标存在。
