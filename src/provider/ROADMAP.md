# ROADMAP — qtcloud-course provider

课程云 API 服务端（Go，FC 部署），Course / Lesson / Scene / Criterion 四资源的事实源；当前正式版 `provider/v0.2.5`（见 [CHANGELOG](CHANGELOG.md)）。本文件管正式发布计划；预发布（alpha / rc）清单见 [TODO.md](TODO.md)。

## 版本计划

| 版本 | 状态 | 范围 |
|:------|:-----|:-----|
| `provider/v0.2.5` | 已发布（2026-12-22） | 课时列表顺序取课程蓝图、ETag 修复 |
| `provider/v0.3.0` | 规划中（正式发布） | 学年模型（破坏性）：`Course.level` 改学年、`difficulty` 下线、学年字典对象 + 引用校验、`高级微观` / `高级宏观` / `高级计量` 同批上架 |

## [0.3.0] — 学年模型（正式发布计划）

课程只保留学年一个层级：`Course.level` 从段位（通识/学科/领域/职业）改为学年，难度 `difficulty` 整体退场。学年不是写死的枚举，而是后台可维护的**学年字典对象**（有序；`Course.level` 存字典 key）；初始字典 `大一 → 大二 → 大三 → 大四 → 研一 → 研二`。与预发布 `rc` 协同：课程云 `provider/v0.3.0-rc` 上线后，qtclass provider `0.6.0-rc` 与 lite 同窗切 `/content` v4。

### Added

- [ ] 学年字典对象 `Level`：字段 `key`（唯一、不可改）/ `label?` / `sortOrder` / `enabled?`；初始六项
- [ ] 写入面 `/levels`：GET / POST / PUT / DELETE 与调序；沿用现有 `role=admin` 鉴权、ETag 护栏与审计
- [ ] 字典护栏：删除/停用被课程引用的字典项须拒绝并返回引用课程；写入校验 `Course.level` 必须命中字典 key（引用完整性，不再枚举校验）

### Changed

- [ ] `Course.level` 取值域改为学年 key；存量数据迁移按 段位→学年：通识→大一、学科→大二、领域→大三、职业→大四（软件工程按 0.6.3 的本意可落大二）
- [ ] API 文档（`docs/api-references/provider/*`、`src/provider/README.md`）与模型文档同步学年字典与 `level` 口径
- [ ] 同批内容：上架 `高级微观`、`高级宏观`、`高级计量`（`level: 研一`）

### Removed

- [ ] `Course.difficulty` 字段、数据与写入校验；段位（通识/学科/领域/职业）与难度（入门/进阶/实训）硬编码枚举退出模型与校验

### Notes

- 破坏性版本：`provider/v0.3.0`（`v0.2.x` 不承载语义变更）；预发布计划见 [TODO.md](TODO.md)
- 下游：qtclass provider `0.6.0`（`/content` v4）与 lite 学年模型同窗切换；旧课堂对 `/content` 版本与 `track` 枚举 fail-closed
- SDK 后置：`quanttide-course-toolkit` 的 `typescript/v0.2.0` 与 `packages/go/v0.2.0` 等课程云与课堂稳定后再写（`Level` 退为 `string`，删除 `LEVELS` / `Levels` 硬编码）
- 验收：`go test ./...`、集成测试（`uv run pytest`）过；`/courses` 回读 `level` 全为学年 key、`difficulty` 消失；`/levels` 初装六项且引用护栏生效
