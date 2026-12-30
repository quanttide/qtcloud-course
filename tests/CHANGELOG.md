# CHANGELOG

## [Unreleased]

### Added

- 新增 `tests/CONTRIBUTING.md`（跨端验收维护规则：只验跨端、根 `pyproject.toml` 为主 scope、`uv run pytest -v` 跑法、合成夹具与隔离环境、tests 发布闸门）；`tests/README.md` 补「这个 scope 的特殊文件」小节，现状指向根 `STATUS.md`，规划指向 provider plan（本地不设 `ROADMAP.md` / `TODO.md`）。

### Changed

- Studio GUI 端到端测试改为真实后台数据担保：起本地 Provider 并注入课程 / 课时 / 场景 / 验收标准，用本地 API 基址编译 Studio，断言课程首页、课程详情、课时工作区真的渲染出后台数据；界面关键字对齐「课程工作室 / 创建课程 / 课时目录 / 学习场景 / 验收标准」；README 同步更新。

## [0.1.0] - 2026-12-15

### Added

- 初始发布：fixtures 校验、Provider HTTP API 端到端测试、CLI 端到端测试与 Studio GUI 自动化测试套件。
