# ROADMAP — qtcloud-course

课程云应用仓（课程内容唯一事实源：Course / Lesson / Scene / Criterion）。各 scope 的版本计划在各自目录内维护，本文件只做跨 scope 索引与当前主线，不重复 scope 细节；版本记录见 [CHANGELOG.md](CHANGELOG.md)。

## Scope 索引

| Scope | 目录 | 规划 | 待办 / 预发布 | 当前版本 |
|:------|:-----|:-----|:-------------|:---------|
| Provider | `src/provider` | [ROADMAP](src/provider/ROADMAP.md) | [TODO](src/provider/TODO.md) | `provider/v0.3.0`（已发布） |
| Lite | `src/lite` | [ROADMAP](src/lite/ROADMAP.md) | — | `lite/v0.2.0`（已发布） |
| Site | `src/site` | [ROADMAP](src/site/ROADMAP.md) | — | `site/v0.1.4` |
| Studio | `src/studio` | [ROADMAP](src/studio/ROADMAP.md) | [TODO](src/studio/TODO.md) | `studio/v0.2.0`（已发布） |
| CLI | `src/cli` | [ROADMAP](src/cli/ROADMAP.md) | — | `cli/v0.3.0`（已发布） |

## 当前主线：学年模型（已发布）

课程只保留学年一个层级：`Course.level` 从段位（通识/学科/领域/职业）改为学年（大一…研二），`difficulty` 下线；学年取值与顺序由后台可维护的学年字典对象承担（`/levels`，初始 `大一 → 大二 → 大三 → 大四 → 研一 → 研二`），`Course.level` 引用字典 key。

- 正式发布：`provider/v0.3.0`、`lite/v0.2.0`、`studio/v0.2.0`、`cli/v0.3.0`（2026-12-23 同批，跳过 rc）
- Provider 计划与验收：[`src/provider/ROADMAP.md`](src/provider/ROADMAP.md)「[0.3.0] — 学年模型（已发布）」；预发布记录：[`src/provider/TODO.md`](src/provider/TODO.md)
- 内容同批：`高级微观经济学` / `高级宏观经济学` / `高级计量经济学`（`level: 研一`，`online: true`）
- 下游：Lite / Studio / CLI 已同步学年字典；qtclass provider `0.6.0` 与 lite `0.7.0` 切 `/content` v4 归 qtclass 规划，另行推进
- SDK 后置：`quanttide-course-toolkit` 的 `typescript/v0.2.0`、`packages/go/v0.2.0`（`Level` 退为 `string`，删除 `LEVELS` / `Levels` 硬编码）待课堂稳定后再写
