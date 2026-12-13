# ROADMAP

> 产品级版本规划。五个 scope 各自 tag 各自发版，没有统一出口。

## 背景

LMS 能力（考核、班级 / 学员、认证、学生端播放器）已全部迁到学习云（`quanttide-learn`），不在本仓。本仓回归**课程制作与供给**单一职责。

## 现状基线

| scope | 做到哪 |
|-------|--------|
| provider | Course / Lesson / Scene / Criterion 四资源 CRUD，OSS 持久化，跑在函数计算上，网关 26 条 |
| lite | 学员站：10 门课入口，有 `lessonId` 的按服务渲染、没有的走成品课件 iframe，本地 5 门有结构化课时 |
| site | 宣传站：一句话、一张结构图、一个入口，51 字，不取课程数据 |
| studio | 课时工作台：Markdown 写课时、预览、存盘（`lesson_md` + `lesson_store` + `directive` 注册表） |
| cli | `api` 子命令读写课程服务，版本仍在 beta |

## 当前要收的口子

### 课程的存在性

- [x] 0 课时的课降 `draft`——`published` 不该表示「这条记录存在」
- [ ] `draft` 要有消费者：lite 的课程入口现在写在 `courses.ts` 里（`online: false`），与服务的 `status` 是两套表达，合成一套

### 内容的两套形态

- [ ] 场景没有正文：服务里 Scene 只有 `id/lessonId/slug/title/verifyTip/videoUrl/choices`，`body` 恒空，lite 的 `ApiScene.body?` 从未取到值
- [ ] Course 没有编排字段：`track / level / audience / description / modules` 只活在 lite 的 `courses.ts` 里，服务无对应字段，正本里也没有
- [ ] 成品课件（iframe）与结构化课时（服务）长期并存，哪些课该收敛到哪一边没有决策

### 交付链

- [ ] lite 课时页返回 HTTP 404（OSS error_document 兜底到 index.html，前端正常但状态码不对）
- [ ] 桶、CDN、provider 函数与触发器都不在 IaC 里，重建要手点
- [ ] crates.io 上还压着 7 月的 `0.1.0` 正式版：`0.1.1-alpha.1` 已发且 `max_version` 已是它，但 `cargo install` 默认跳过 pre-release、仍装 `0.1.0`。要真装到新版，只能 yank `0.1.0` 或发一个稳定版

## 技术栈：studio 不动，provider 与 cli 保持现语言

**2026-12-05 评估过把 provider 与 cli 换成 TypeScript，结论是不换。**

换的理由不是「少几门语言」，是把内容模型搬进编译期——同一套模型有 course-toolkit 的 go / python / dart 三份包，lite 手写 `src/api.ts` 的三组类型。但迁移的代价大于收益：provider 换 TS 要逐字段对拍旧版输出才能切，cli 换成 npm 分发则用户侧要有 Node、且阻塞在 Rust 的 `quanttide-agent`。两个 provider（course / drama）都保持 Go。

**studio 为什么不换**

Flutter 一条代码库覆盖 macOS / Windows / Linux / Web，桌面端 `dart:io` 直读写 `data/profile` 正本目录——「打开正本、保存即写回」是它的核心能力。候选方案逐个否掉：

- React Native：macOS / Windows 是微软两个独立项目（0.83 / 0.85，主线 0.88），Linux 无方案；RN 的代码编辑器生态最新包停在 2022 年；文件系统只能落在 2022 年停更的 react-native-fs 或平台支持未明说的 blob-util 上
- NodeGUI（Qt6）：TS 里唯一还活着的原生桌面方案，但 ARM macOS 仍在「尝试」（v0.74.1 发布说明原话），装它要自带 CMake3 从源码构建
- Electron / Tauri：都是壳，已排除

## 质量门禁

- [ ] provider：`go test ./...` 覆盖率 90%+
- [ ] studio：`flutter test` + `dart analyze` 进 CI
- [ ] site / lite：`npm run lint` + `npm test` + `npm run build` 三绿才发版
- [ ] cli：`cargo fmt --check` + `clippy -D warnings` + `cargo test`
