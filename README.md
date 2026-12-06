# 量潮课程云

AI原生课程研发与授课中心。

## 技术栈

- `src/provider`：Go 服务端（课程内容 API，Course / Lesson / Scene / Criterion 四资源）
- `src/lite`：学员站（React + Vite，课程列表 + 课时页 + 成品课件）
- `src/site`：宣传站（React + Vite，一句话、一张结构图、一个入口）
- `src/studio`：Flutter 课时工作台（Markdown 写课时、预览、存盘）
- `src/cli`：Rust 命令行（读写课程服务）

## Provider 存储

- 内存（默认，测试/开发）：`QTCLOUD_COURSE_STORE=memory`
- 对象存储 OSS（生产，FC 可读写、容器回收数据仍在）：`QTCLOUD_COURSE_STORE=oss` +
  `QTCLOUD_OSS_ENDPOINT` / `QTCLOUD_OSS_BUCKET` / `QTCLOUD_OSS_ACCESS_KEY_ID` /
  `QTCLOUD_OSS_ACCESS_KEY_SECRET`——每表一个对象（`courses.json`、`lessons.json` 等，全量实体列表），
  懒加载 + 写时全量覆盖原子写

> 持久化方案由 SQLite 本地文件更换为 OSS（解决 FC 无持久化问题），详见
> [docs/dev-guide/upgrade.md](docs/dev-guide/upgrade.md)。
