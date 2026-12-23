# ROADMAP — qtcloud-course

课程云应用仓（课程内容唯一事实源：Course / Lesson / Scene / Criterion）。各 scope 的版本计划在各自目录内维护，本文件只做跨 scope 索引与当前主线，不重复 scope 细节；版本记录见 [CHANGELOG.md](CHANGELOG.md)。

## Scope 索引

| Scope | 目录 | 规划 | 待办 / 预发布 | 当前版本 |
|:------|:-----|:-----|:-------------|:---------|
| Provider | `src/provider` | [ROADMAP](src/provider/ROADMAP.md) | [TODO](src/provider/TODO.md) | `provider/v0.2.5`；`0.3.0` 规划中 |
| Lite | `src/lite` | [ROADMAP](src/lite/ROADMAP.md) | — | `lite/v0.1.3` |
| Site | `src/site` | [ROADMAP](src/site/ROADMAP.md) | — | `site/v0.1.4` |
| Studio | `src/studio` | [ROADMAP](src/studio/ROADMAP.md) | [TODO](src/studio/TODO.md) | `studio/v0.1.1` |
| CLI | `src/cli` | [ROADMAP](src/cli/ROADMAP.md) | — | `cli/v0.2.1-alpha.2` |

## 当前主线：学年模型（provider/v0.3.0）

`Course.level` 从段位（通识/学科/领域/职业）改为学年（大一…研二），`difficulty` 下线；学年取值与顺序改由后台可维护的学年字典对象承担（初始 `大一 → 大二 → 大三 → 大四 → 研一 → 研二`），`Course.level` 引用字典 key。

- 正式发布计划：[`src/provider/ROADMAP.md`](src/provider/ROADMAP.md)「[0.3.0] — 学年模型（正式发布计划）」
- 预发布计划（alpha / rc）：[`src/provider/TODO.md`](src/provider/TODO.md)
- 内容同批：`高级微观` / `高级宏观` / `高级计量`（`level: 研一`）
- 下游切换：`provider/v0.3.0-rc` 预发布上线后，qtclass provider `0.6.0-rc` 与 lite 同窗切 `/content` v4；SDK `quanttide-course-toolkit`（`typescript/v0.2.0`、`packages/go/v0.2.0`）稳定后再写
