# ROADMAP

> 产品级版本规划，侧重测试与文档。各 scope 详细路线图见 `src/*/ROADMAP.md`。

## 背景

LMS 能力（考核、班级 / 学员、认证、学生端播放器）已全部迁移至 [qtcloud-learn](../qtcloud-learn/ROADMAP.md)
（量潮学习云），本仓库回归**课程制作**单一职责。

**现状基线：**

- Studio：Scene 编辑器 / 分支选项 / 本地持久化 / JSON 导入导出 已完成
- Provider：课程内容 API（program / course / phase / lesson / scene）已就绪，SQLite 与视频上传待实施
- CLI：课程数据管线（`course` / `validate` / `import` / `export`）已发布 v0.1.0

## [v0.1] — 课程制作完善（进行中）

> **目标**：Studio 作为独立本地软件完成课程制作，编辑内容持久化不丢失。

### 交付物

- [x] Scene 编辑器 —— 创建/编辑/删除/排序场景和步骤
- [x] 分支选项 UI —— 步骤内分支选择、跳转目标场景配置
- [x] 本地模式默认 —— 不依赖 Provider API，默认读取本地 JSON
- [x] 本地持久化 —— 编辑内容自动保存到 `~/.qtcloud-course/data/`
- [x] JSON 导出/导入 —— 文件选择器导入导出课程结构

### 测试

- [x] Studio：`dart analyze` 零报错
- [x] Studio：`flutter test` 全部通过
- [ ] CI：push 自动跑 `flutter test` + `dart analyze`

### 文档

- [ ] README 更新：本地模式说明、开发指南

## [v0.2] — 课程生产链路（规划中）

> **目标**：课程内容可发布、可同步、可供给学习云。

### 交付物

- [ ] 课程上架流程（草稿 → 审核 → 发布）
- [ ] 互动视频上传与管理（Provider 视频上传 API）
- [ ] CLI `publish` / `sync` 子命令
- [ ] 课程数据对接 `qtcloud-learn`（内容供给学习云）

### 测试

- [ ] CLI publish / sync 测试
- [ ] 集成测试：制作 → 上架 → 供给学习云

### 文档

- [ ] 上架流程文档
- [ ] 部署文档（视频存储）

## 待定 — 技术栈：语言统一（未开工）

**2026-12-05 决定：studio 继续用 Flutter；provider 与 cli 计划换 TypeScript，暂不开工。**

换的理由不是「少几门语言」，是把内容模型搬进编译期。今天的实况：同一套模型有 course-toolkit 的 go / python / dart 三份包，lite 手写 `src/api.ts` 的三组类型，studio 与 lite 之间靠「字段改动必须同步」的人为约定。一个共享的 TS 类型包能把这类不一致变成编译错误。

**顺序与判据**

1. 先加模型包：`quanttide-course-toolkit/packages/ts`，lite 立刻改用它——不动 Go/Rust 一行代码，先把今天的手抄成本吃掉
2. 再搬 provider：验收判据是输出逐字段一致——先留一份 Go 版对当前数据桶的 dump 当基准，TS 版跑同一份数据比对，不一致不许切；迁移期两版可同时读同一个桶，出事能立刻退回
3. 最后搬 cli：阻塞在 `quanttide-agent`（Rust crate，提供 `Message` / `LLM` / `parse_structured_output`），需要 TS 实现或改直连 LLM；分发方式从 cargo / crates.io 换成 npm，用户侧要有 Node
4. `tests/` 的 pytest 跟着 provider 一起换

**studio 为什么不动**

Flutter 一条代码库覆盖 macOS / Windows / Linux / Web，桌面端 `dart:io` 直读写 `data/profile` 正本目录——「打开正本、保存即写回」是它的核心能力。候选方案逐个否掉：

- React Native：macOS / Windows 是微软两个独立项目（0.83 / 0.85，主线 0.88），Linux 无方案；RN 的代码编辑器生态最新包停在 2022 年；文件系统只能落在 2022 年停更的 react-native-fs 或平台支持未明说的 blob-util 上
- NodeGUI（Qt6）：TS 里唯一还活着的原生桌面方案，但 ARM macOS 仍在「尝试」（v0.74.1 发布说明原话），装它要自带 CMake3 从源码构建
- Electron / Tauri：都是壳，已排除

## 质量门禁

- [ ] `go test ./... -count=1` 保持 90%+ 覆盖率
- [ ] `flutter test` + `dart analyze` CI 门禁
- [ ] 各版本发布前 CLI 验证流程可脚本化跑通
