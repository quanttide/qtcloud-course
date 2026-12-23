# ROADMAP — qtcloud-course lite

课程云学员站（React + Vite）。当前版本 `lite/v0.2.0`（见 [CHANGELOG](CHANGELOG.md)）。

## 版本计划

| 版本 | 状态 | 范围 |
|:------|:-----|:-----|
| `lite/v0.1.3` | 已发布（2026-12-16） | 全部课时结构化渲染，淘汰成品课件 |
| `lite/v0.2.0` | 已发布（2026-12-23） | 学年字典驱动分组；解耦 SDK 旧 `Level` / `LEVELS` / `groupByLevel` |

## [0.2.0] — 学年模型（已发布：2026-12-23）

- [x] 学年字典 `GET /levels` 驱动分组：按 `sortOrder` 升序，标题 `label ?? key`，空学年跳过，字典里查不到的学年归尾
- [x] 解耦 `quanttide-course@0.1.0` 的 `Level` / `LEVELS` / `groupByLevel` 硬编码：本地维护 `Course` / `Lesson` / `Level` / `CourseList` 模型与分组规则
- [x] 课程卡 / 课程页 / 首页说明改为学年口径；README 与文档同步
- [x] 单测覆盖字典乱序排序、未知学年归尾、空学年归未指定学年、`label ?? key`
