# 量潮课程云文档

qtcloud-course 的文档源文件，用 MyST Markdown 写，发布到 [docs.course.cloud.quanttide.com](https://docs.course.cloud.quanttide.com)。文档按读者和要回答的问题分四个分区：产品介绍给决策者与新参与者，做意图锚点；用户指南给做事的人，写按角色的操作线；开发指南给开发者与 agent，写领域模型、研发循环、界面行为契约与视觉规范；API 参考给集成方，写机器调用的现行契约。

## 目录

- `intro/` — 产品介绍：为什么要有课程云、围着什么转、对外交付什么、与其它云的边界。
- `user-guide/` — 用户指南：按角色与动作线写怎么把事情做成（入口 `index.md`）。
- `dev-guide/` — 开发指南：领域模型与研发循环（`domain.md`）、界面行为契约（`ui/`）、Studio 视觉设计规范（`studio.md`）；入口 `index.md`。
- `api-references/` — API 参考：只放机器契约（provider HTTP 接口与命令行）。
- `README.md` — 站点首页与入口导航。
- `myst.yml` — 站点标题、描述与目录配置。

## 内容

### 产品介绍

- [产品介绍](intro/index.md) — 课程云是课程研发的基座：需求与事例两股原料、课程与课时一份结晶、对外交付的能力、与其它云的边界。

### 用户指南

- [用户指南入口](user-guide/index.md) — 按角色列入口与「看到什么算成」。
- [Studio 操作指南](user-guide/studio.md) — 课程负责人、教研、内容编辑与教师在 Studio 的课程、蓝图、课时、场景、验收标准与上架。
- [Lite 使用指南](user-guide/lite.md) — 教师备课与课堂展示；学员与访客看课。
- [宣传站（Site）](user-guide/site.md) — 访客看到的一句话、一张结构图与唯一入口。

### 开发指南

- [开发指南入口](dev-guide/index.md) — 本分区读什么。
- [领域模型与研发循环](dev-guide/domain.md) — 领域对象与关系（课程、课时、场景、验收标准、学年字典与教学层）、需求/事例 → 蓝图 → 课程与课时 → 上架 → 反馈回流、端位与边界。
- [Studio 视觉设计规范](dev-guide/studio.md) — Studio 编辑工作室与创作工作台方向的视觉语言、设计令牌、排版与组件视觉规范、骨架尺寸与页面连续性。
- [界面行为契约总览](dev-guide/ui/index.md) — 页面实现要守的约束。
  - [Studio 界面行为契约](dev-guide/ui/studio/index.md) — [课程首页](dev-guide/ui/studio/course-home.md) · [课程详情](dev-guide/ui/studio/course-detail.md) · [课时操作](dev-guide/ui/studio/lesson.md) · [场景展示页](dev-guide/ui/studio/scene-view.md) · [场景编辑器](dev-guide/ui/studio/scene-editor.md) · [验收标准操作](dev-guide/ui/studio/criterion.md) · [教学层与计划组装](dev-guide/ui/studio/teaching-plan.md) · [登录](dev-guide/ui/studio/login.md)
  - [Lite 界面行为契约](dev-guide/ui/lite.md) — 路由、数据来源与三页状态。
  - [Site 界面行为契约](dev-guide/ui/site.md) — 单页静态输出、唯一入口与构建发布契约。

### 参考

- [Provider API 参考](api-references/provider/index.md) — 课程 / 课时 / 场景 / 验收标准与课程蓝图、计划组装的路由、字段与错误码。
- [命令行参考](api-references/cli.md) — `qtcloud-course` 按 `course` / `lesson` / `scene` / `criterion` 四组资源的读写命令。

## 这个 scope 的特殊文件

- [README.md](README.md)（本页）— 分区索引与读者边界
- [CHANGELOG.md](CHANGELOG.md) — 文档内容变更
- [CONTRIBUTING.md](CONTRIBUTING.md) — 文档维护规则与文档站发布闸门
- 现状（当前版本、tag、线上回读）只看根 [STATUS.md](../STATUS.md)；长期固定规则看根 [CONTRIBUTING.md](../CONTRIBUTING.md)；AI 维护特殊文件的规则看根 [AGENTS.md](../AGENTS.md)
- 规划正本在 provider plan（根 `CHANGELOG.md` 的迁移条目列出 root / lite / cli / studio / provider / site；docs 未在其中，状态未核实），本目录不设 `ROADMAP.md` / `TODO.md`

## 本地预览

需要 Node.js 与 MyST：

```bash
npm install -g mystmd
cd docs
myst start
```

构建静态页用 `myst build --html`，产物在 `docs/_build/html`。

## 发布

推 `docs/v<版本>` 标签触发 [deploy-docs.yml](../.github/workflows/deploy-docs.yml)：构建 MyST HTML → terraform 只 apply docs 资源（桶、CDN、DNS）→ 上传 OSS → 刷新 CDN。
