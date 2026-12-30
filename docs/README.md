# 量潮课程云文档

qtcloud-course 的文档源文件，用 MyST Markdown 写，发布到 [docs.course.cloud.quanttide.com](https://docs.course.cloud.quanttide.com)。文档按读者分四个分区：产品介绍给决策者与新参与者，做意图锚点；其余三个分区分别给教师、开发者与集成方。

## 目录

- `intro/` — 产品介绍：为什么要有课程云、围着什么转、与其它云的边界。
- `api-references/` — 课程云接口、命令行与 site / lite / studio 三个界面的页面参考与开发契约。
- `user-guide/` — 教师使用指南。
- `dev-guide/` — 视觉设计规范与开发方案。
- `README.md` — 站点首页与入口导航。
- `myst.yml` — 站点标题、描述与目录配置。

## 内容

- [产品介绍](intro/index.md) — 课程云是课程研发的基座：需求与事例两股原料、课程与课时一份结晶、对外交付的能力。
- [Provider API 参考](api-references/provider/index.md) — 课程 / 课时 / 场景 / 验收标准与课程蓝图、计划组装的路由、字段与错误码。
- [命令行参考](api-references/cli.md) — `qtcloud-course` 按 `course` / `lesson` / `scene` / `criterion` 四组资源的读写命令。
- [Lite 教师使用指南](user-guide/lite.md) — 教师浏览课程、备课与课堂展示的操作说明。
- [Studio 教师使用指南](user-guide/studio.md) — 教师创建课程、课时、场景与验收标准的操作说明。
- [Studio 视觉设计规范](dev-guide/studio.md) — Studio 编辑工作室与创作工作台方向的视觉语言、设计令牌、排版与组件视觉规范、骨架尺寸与页面连续性。
- [Site 页面参考](api-references/site.md) — 宣传站的页面结构、唯一入口与结构图。
- [Lite 页面参考](api-references/lite.md) — 学员站三页路由与结构化课时（分步场景与验收）的操作。
- [Studio 页面参考](api-references/studio/index.md) — 课程内容管理界面的课程、课时、场景、验收标准编辑与登录，以及交互行为与开发契约。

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
