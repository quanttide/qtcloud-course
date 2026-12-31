# 文档维护规则（qtcloud-course docs）

本文件放 `docs/` 长期适用的文档维护规则：文档怎么分、怎么写、怎么改、怎么发。产品与工程固定规则仍在仓根 [CONTRIBUTING.md](../CONTRIBUTING.md)；AI 维护特殊文件的规则见仓根 [AGENTS.md](../AGENTS.md)。

## 1. 分区与读者边界

文档用 MyST Markdown 写，站点配置见 [myst.yml](myst.yml)，发布到 <https://docs.course.cloud.quanttide.com>。文档按读者和要回答的问题分四个分区：

- **产品介绍 `intro/`**：给决策者与新参与者，做意图锚点——为什么要有课程云、围着什么转、对外交付什么、与其它云的边界。只写意图与叙事（散文成稿），不写字段名、接口路径、命令、枚举、操作步骤、设计细节与报价；它是产品意图的唯一出处，其他分区不复述定位长句。
- **用户指南 `user-guide/`**：给在课程云里做事的人（课程负责人与教研、教师与助教、内容管理员 / 编辑、学员与访客），按角色与动作线写怎么把事情做成（前置 → 动作 → 看到什么算成），只写用户操作与可见结果。字段名、接口、枚举值、保存 / 校验语义、实现约束不写在这里，链到 `dev-guide/ui/`；入口 `user-guide/index.md`。
- **开发指南 `dev-guide/`**：给开发者与 agent，写各端分工、仓库结构与本地验证（`index.md`）、界面行为契约（`ui/`：页面布局与区域职责、字段与校验、保存语义、鉴权、错误反馈、状态）与视觉设计规范（`studio.md`）。字段校验 / 保存 / 鉴权 / 错误归这里；入口 `dev-guide/index.md`。工程认识不在文档站写：领域模型、研发循环、端位与边界、术语改名前案与工程判断由软件工程档案承载。
- **API 参考 `api-references/`**：只放机器契约——给集成方的课程云 Provider HTTP 接口（课程 / 课时 / 场景 / 验收标准、学年字典、课程蓝图与计划组装）与 CLI 命令行参考。页面参考不再单列在 `api-references`，页面实现约束在 `dev-guide/ui/`。`api-references/` 是现行契约，尚未合入路由的端点单列「规划中」并标注不可调用。

分区职责与入口的正本在 [README.md](README.md)。

## 2. 同一事实只写一处

每篇只写自己分区的事实，跨分区用链接，不互相抄。产品介绍的细节上限见第 1 节红线；用户操作写在 `user-guide/`，字段校验 / 保存 / 鉴权 / 错误与界面行为契约写 `dev-guide/ui/`，设计规范写在 `dev-guide/studio.md`，机器契约写在 `api-references/`。现状只写在仓根 [STATUS.md](../STATUS.md)；规划正本为仓根 [ROADMAP.md](../ROADMAP.md)，本目录不设 `ROADMAP.md` / `TODO.md`，文档里不写版本计划与建议版本号；已发布变更写 [CHANGELOG.md](CHANGELOG.md)。章节目录随对应文档一起更新，文档节奏与职责见 [README.md](README.md)。

## 3. 命名与术语归用户

产品名、版本名与界面概念照用户叫法书写，不新造概念词；界面概念只使用课程、课时、场景、验收标准与 Provider 教学层字段，不引入已被收敛的自造概念（如课程工作室、课程概览、教学方案、学习场景、课程管理、场景核对 / 验收核对）。发现文档与实现名不副实只报告，不自行改名。

## 4. 链接与导航

文档站内的互链用相对路径，合并前核对目标存在，不留坏链；指向仓根文件（STATUS、CONTRIBUTING 等）的链接用 GitHub 绝对地址，文档站上也能点开。文件移动或改名时同轮修好全部入链，并在 [CHANGELOG.md](CHANGELOG.md) 里记一笔。改完在仓库根跑链接自检（检查 `docs/` 下 Markdown 相对链接是否指向真实文件）。

## 5. 历史不改写

已发布的 CHANGELOG 条目与历史报告不重写；需要更正时写新的更正条目或当轮报告里留痕。`docs/CHANGELOG.md` 的已发布版本条目同理。

## 6. 目标设计与「规划中」

文档描述尚未上线的目标设计时，在开头写明状态（如「待验收」/「待改」规则状态），并指向 STATUS.md 查现状。API 参考中尚未合入路由的端点单列「规划中」，不得混进现行契约。

## 7. 变动要过 CHANGELOG

每轮文档变更在 [CHANGELOG.md](CHANGELOG.md) 的 `Unreleased` 段记一条（`Added` / `Changed` / `Fixed`），写明改了哪些文档与口径；不把计划写成已完成。发布时把 `Unreleased` 条目切到版本条目（如 `[0.1.3] - 日期`）。

## 8. 文档站发布闸门

文档站走 `docs/*` tag 线，发布按顺序执行：

1. `cd docs && myst build --html` 通过（产物在 `docs/_build/html`）。
2. 全库相对链接自检通过，术语与状态一致性复核通过（已发布历史 CHANGELOG 不计）。
3. `docs/CHANGELOG.md` 的 `Unreleased` 切出版本条目。
4. 提交并推送 main 后再推 `docs/v<版本>` tag（tag 指向远端已有提交，已发 tag 不移动）。
5. 盯 [deploy-docs.yml](../.github/workflows/deploy-docs.yml) 的 Deploy Docs run 逐 job 到 success。
6. 线上回读文档站（首页与各分区页面返回 200，新文案命中、旧文案消失）。
7. 同轮回填根 [STATUS.md](../STATUS.md) 的 Docs 行与 `docs/CHANGELOG.md` 的发布证据。

版本号、打 tag 与正式发布由用户拍板，AI 不自行改版本、不打 tag、不做部署。
