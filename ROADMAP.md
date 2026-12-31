# ROADMAP

本仓规划正本（2026-12-30 起；此前指向 provider plan 的规则取消）。现状事实只看 [STATUS.md](STATUS.md)，已发布变更看各 scope `CHANGELOG.md`。版本号与发布由用户拍板，本文件不写版本号。

## 术语与结构改名（待做）

定案见 [docs/dev-guide/domain.md](docs/dev-guide/domain.md) 的「术语与结构（待改 · 未落地）」节：课程目标 / 课程大纲 / 课时目标 / 课时大纲 / 环节 / 评分细则 / 案例 / 教案，目标/意图合并为目标，验收标准换成评分细则，场景换成环节。

- [ ] provider：领域模型改名与字段调整（`requirement` + `intent` → `goal`；课程蓝图 → 课程大纲 `outline`；课时蓝图 → 课时大纲 `lessonOutline`；场景 → 环节 `section`；验收标准 → 评分细则 `rubric` 带分值；例子 → 案例 `case`；计划 → 教案 `lessonPlan`；组装 → 备课，提示词预览 → 备课预览）；`quanttide-course-toolkit` 共享类型跨仓改动须用户发令
- [ ] studio / lite / cli / tests：字段与界面文案跟随（「场景编辑器」「场景展示页」→「环节编辑器」「环节展示页」等）
- [ ] docs：`dev-guide/domain.md`、`dev-guide/ui/`、`api-references/`、`user-guide/` 换词，删掉「学习云完成记录 `criterion_id`」旧说法
- [ ] 发布后回填 STATUS.md
