# 开发指南

本分区给开发者与 agent：各端分工、仓库结构与本地验证。产品意图与定位见 [产品介绍](../intro/index.md)，用户操作线见 [用户指南](../user-guide/index.md)，机器调用的接口契约见 [API 参考](../api-references/provider/index.md)；各 scope 当前版本、tag 与线上事实只看根 [STATUS.md](../../STATUS.md)。

## 端位分工

| 端 | 目录 | 职责 |
| --- | --- | --- |
| provider | `src/provider` | 领域实体与 HTTP API，课程内容正本 |
| studio | `src/studio` | 课程内容编辑台（Flutter）：通过 Provider API 维护课程、课时、场景、验收标准与教学层 |
| lite | `src/lite` | 课程站（React + Vite）：课程清单 → 课程页 → 课时页；教师备课展示与学员看课 |
| site | `src/site` | 宣传站（React + Vite）：一句话、一张结构图、一个入口 |
| cli | `src/cli` | 命令行（Rust）：AI 与自动化的读写入口，资源名固定单数 |

- **下游课堂（qtclass）**：经 API 读 `/courses`、`/lessons`、`/levels`，不直读课程云的存储；课堂只下发已上架课程与已发布课时。展示层组装（目录卡片、播放器 segments 等）属应用侧职责，课程云只出内容实体。
- **身份云（qtcloud-auth）**：提供登录身份与管理员令牌；写入面须带管理员令牌，读接口公开；课程云不保存账号。
- **领域模型**：单一事实源在 provider 自己的 `internal/domain`（课程、课时、场景、验收标准与教学层字段，不再复用外部 toolkit 的 Go 类型）。

## 本地验证

| 端 | 常用命令 |
| --- | --- |
| provider | `go vet ./...` / `go test ./...` |
| studio | `flutter analyze` / `flutter test` |
| lite | `npm ci` / `npm run lint` / `npm test` / `npm run build` |
| site | `npm ci` / `npm test` / `npm run build` |
| cli | `cargo fmt --check` / `cargo clippy --all-targets -- -D warnings` / `cargo test` |

## 页面契约与视觉

- [界面行为契约](ui/index.md) — 页面实现要守的约束：路由与数据来源、页面布局与区域职责、字段与校验、保存语义、鉴权、错误反馈、状态（Studio、Lite、Site）
- [Studio 视觉设计规范](studio.md) — 视觉方向与原则、设计令牌、排版与组件视觉规范、骨架与尺寸、页面连续性

划分：设计信息在 `studio.md`，交互与数据行为契约在 `ui/`，两者不互相复制，契约细节以 `ui/` 为准。
