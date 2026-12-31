# 量潮课程云 (`qtcloud-course`)

AI 原生课程研发与授课中心。

## 定位

课程云是量潮的课程内容域：课程、课时、场景与验收标准以课程服务（Provider）的数据桶为唯一事实源，供教师备课时与课堂展示使用，并向下游课堂（qtclass-provider）提供 `/courses`、`/lessons` 与 `/levels` 读取。课程层级只有学年一个字段（`Course.level` 存学年字典 key），课程与课时各有上架开关（`Course.online`、`Lesson.status`）。

## 仓库结构

```
src/
├── provider/  # 服务端（Go）：课程 / 课时 / 场景 / 验收标准四资源 API
├── lite/      # 学员站（React + Vite）：课程清单 + 课程页 + 结构化课时页
├── site/      # 宣传站（React + Vite）：一句话、一张结构图、一个入口
├── studio/    # 课程编辑台（Flutter）：课时工作台，通过 Provider API 管理四资源
└── cli/       # 命令行（Rust）：读写课程服务与学年字典、蓝图 / 例子 / 计划
docs/          # 文档 scope（四分区：intro / api-references / user-guide / dev-guide）
tests/         # 跨端验收 scope（Provider / CLI / Studio 端到端与 fixture 校验）
pyproject.toml # 主 scope 的 Python 项目定义（项目名=仓库名、tests 版本、pytest 配置）
```

## 技术栈

- `src/provider`：Go 服务端（课程内容 API，Course / Lesson / Scene / Criterion 四资源）
- `src/lite`：学员站（React + Vite，课程清单 + 课程页 + 结构化课时页）
- `src/site`：宣传站（React + Vite，一句话、一张结构图、一个入口）
- `src/studio`：Flutter 课时工作台（Markdown 写课时、预览、存盘）
- `src/cli`：Rust 命令行（读写课程服务）

## Provider 存储

- 内存（默认，测试/开发）：`QTCLOUD_COURSE_STORE=memory`
- 对象存储 OSS（生产，FC 可读写、容器回收数据仍在）：`QTCLOUD_COURSE_STORE=oss` +
  `QTCLOUD_OSS_ENDPOINT` / `QTCLOUD_OSS_BUCKET` / `QTCLOUD_OSS_ACCESS_KEY_ID` /
  `QTCLOUD_OSS_ACCESS_KEY_SECRET`——每表一个对象（`courses.json`、`lessons.json` 等，全量实体列表），
  懒加载 + 写时全量覆盖原子写

> 持久化方案由 SQLite 本地文件更换为 OSS（解决 FC 无持久化问题）。

## 特殊文件与规划

- [STATUS.md](STATUS.md) — 各 scope 当前版本、tag、发布与线上回读事实
- [AGENTS.md](AGENTS.md) — AI 维护特殊文件的规则
- [CONTRIBUTING.md](CONTRIBUTING.md) — 测试分层、发布流程与各 scope 版本线
- [ROADMAP.md](ROADMAP.md) — 本仓规划正本（版本规划与验收）
- [TODO.md](TODO.md) — 预发布版本规划与可动手条目（由 ROADMAP 分解）
- 规划正本为根 [ROADMAP.md](ROADMAP.md)，预发布记录在根 [TODO.md](TODO.md)；各 scope 不单设 `ROADMAP.md` / `TODO.md`。

## 文档

- [文档站](https://docs.course.cloud.quanttide.com) — 产品介绍、API 参考、用户指南与开发指南（`docs/*` tag 发布）
- [产品介绍](docs/intro/index.md) — 课程云为什么存在、围着什么转
- [文档分区与索引](docs/README.md) — docs scope 入口：四个分区各写什么
- [测试 scope](tests/README.md) — 跨端验收目录与跑法
- 各端入口：[provider](src/provider/README.md) · [lite](src/lite/README.md) · [site](src/site/README.md) · [studio](src/studio/README.md) · [cli](src/cli/README.md)

## 开发

单元测试与集成测试的跑法见 [CONTRIBUTING.md](CONTRIBUTING.md)：

```bash
# Provider 单元测试
cd src/provider && go test ./... -count=1 -cover

# 跨端集成测试（仓库根）
uv run pytest -v
```
