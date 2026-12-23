# ROADMAP — qtcloud-course cli

课程云 CLI（Rust），读写课程 / 课时 / 场景 / 验收标准与学年字典。当前版本 `cli/v0.3.0`（见 [CHANGELOG](CHANGELOG.md)）。

## 版本计划

| 版本 | 状态 | 范围 |
|:------|:-----|:-----|
| `cli/v0.2.1-alpha.2` | 已发布（2026-12-16） | 教学层字段与三级命令配套 |
| `cli/v0.3.0` | 已发布（2026-12-23） | 新增 `level` 学年字典命令组（`/levels`） |

## [0.3.0] — 学年字典命令（已发布：2026-12-23）

- [x] 新增 `level` 资源组：`list` / `get` / `create` / `update` / `delete` 对接 `/levels`，写入需管理员令牌（`id` 即 key）
- [x] `Resource::Level` 与本地 `/levels` 路由声明；补 Rust 单元测试、`--help` 测试与端到端 CRUD 测试
- [x] README、帮助文案与集成测试夹具同步学年口径
