# qtcloud-course-provider

量潮课程云服务端。提供课程研发与教学管理的 RESTful API；课程 / 课时 / 场景 / 验收标准等内容实体以本服务的数据桶（OSS）为唯一事实源。

下游消费者：qtclass-provider 通过 `<API_BASE>/qtcloud-course` 读取 `/courses`、`/lessons` 与 `/levels`（qtclass 不直读课程云桶）；课程层级（学年）由 `/levels` 学年字典维护，`Course.level` 存字典 key；写入面供内容维护使用。

## 技术栈

- Go 1.26
- `net/http` 增强 ServeMux；仓储与泛型 CRUD 用 `quanttide-core-toolkit`（`repo` / `crud`）
- 存储：默认内存；`QTCLOUD_COURSE_STORE=oss|local` 时每表一个 `{table}.json` 快照对象


## 生产构建

```bash
go build -o bin/server ./cmd/server
```

---

## 快速开始

```bash
go run ./cmd/server
```

写入面（POST / PUT / DELETE）需 `Authorization: Bearer <token>` 且身份账号为管理员（经 qtcloud-auth `/userinfo` 核对，基址由 `QTCLOUD_API_BASE_URL` 派生 `<base>/qtcloud-auth`）；读接口公开；读写响应带表快照 `ETag`，PUT 可带 `If-Match` 回 412 护栏。

服务默认监听 `:8080`，可通过 `LISTEN_ADDR` 环境变量覆盖：

```bash
LISTEN_ADDR=:9090 go run ./cmd/server
```

## 方案组装

课程与课时带需求（requirement）、意图（intent）、蓝图（blueprint）字段；课程下挂蓝图（章结构）、例子（计划输入）与计划（组装出的正式文本），契约见课程域规格 alpha.4 与 `docs/api-references/provider/`。

计划由大模型组装（OpenAI 兼容 `/chat/completions`）：`LLM_API_KEY`（缺省回退 `DEEPSEEK_API_KEY`）、`LLM_BASE_URL`、`LLM_MODEL`；密钥未配置或上游失败时组装端点回 502，读接口与提示词预览不受影响。


## 文档与规划

- 仓库入口：[README](../../README.md) · AI 特殊文件规则 [AGENTS.md](../../AGENTS.md) · 现状 [STATUS.md](../../STATUS.md) · 固定规则 [CONTRIBUTING.md](../../CONTRIBUTING.md)
- 本端变更历史：[CHANGELOG.md](CHANGELOG.md)
- 规划正本在 provider plan 的 `provider` scope；本目录不设 `ROADMAP.md` / `TODO.md`

## 测试

```bash
go test ./... -count=1 -cover
```
