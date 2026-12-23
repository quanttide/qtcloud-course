# ROADMAP — qtcloud-course studio

课时工作台（Flutter），课程云四资源编辑台（Course / Lesson / Scene / Criterion）。当前版本 `studio/v0.2.0`（见 [CHANGELOG](CHANGELOG.md)）。

## 版本计划

| 版本 | 状态 | 范围 |
|:------|:-----|:-----|
| `studio/v0.1.1` | 已发布（2026-12-18） | 教学层字段、课程蓝图、例子版本与计划组装 |
| `studio/v0.2.0` | 已发布（2026-12-23） | 接入学年字典：编辑下拉与展示改读 `/levels`（`label ?? key`） |

## [0.2.0] — 学年模型（已发布：2026-12-23）

- [x] 新增 `CourseLevel` 模型与 `CourseRepository.listLevels`（`GET /levels`，按 `sortOrder` 升序）
- [x] 课程编辑学年下拉由字典生成（`label ?? key`）；当前课程不在字典中时保留原值，空值「未指定学年」
- [x] 课程详情基本信息与课程首页列表副标题按学年展示；「所属段」改为「学年」
- [x] 学年字典取不到时保留上次结果，不阻塞课程列表

直接可动手的细节见 [TODO.md](TODO.md)（「下一刀」条目）。
