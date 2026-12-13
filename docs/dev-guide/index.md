# 开发指南

量潮课程云的开发指引。

## 五个组件

| 组件 | 路径 | 语言 | 干什么 | 线上 |
|------|------|------|--------|------|
| provider | `src/provider` | Go | 课程内容 API（Course / Lesson / Scene / Criterion 四资源） | `api.quanttide.com/qtcloud-course` |
| lite | `src/lite` | React + TS | 学员站：课程列表、课时页、成品课件 | `lite.course.cloud.quanttide.com` |
| site | `src/site` | React + TS | 宣传站：一句话、一张结构图、一个入口 | `course.cloud.quanttide.com` |
| studio | `src/studio` | Flutter | 课时工作台：Markdown 写课时、预览、存盘 | `studio.course.cloud.quanttide.com` |
| cli | `src/cli` | Rust | 命令行读写课程服务 | crates.io |

## 文档

- [users.md](users.md) — 五个组件各服务谁：只有课程作者，学员是视角不是用户
- [architecture.md](architecture.md) — 组件分层与数据流
- [data-model.md](data-model.md) — 服务端四资源的字段对照
- [testing.md](testing.md) — 各组件门禁
- [upgrade.md](upgrade.md) — provider 升级与 OSS 持久化
- [roadmap.md](roadmap.md) — 待办与判断记录
- [design-reflection-2026-12-06.md](design-reflection-2026-12-06.md) — 站点照抄产品仓的设计偏差反思（归档，勿改）

内容正本不在本仓，在 `data/profile`（子模块 `quanttide-profile-of-course-development`）。
