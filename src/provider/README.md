# qtcloud-course-provider

量潮课程云服务端。提供课程研发与教学管理的 RESTful API；课程 / 课时 / 场景 / 验收标准等内容实体以本服务的数据桶（OSS）为唯一事实源。

下游消费者：qtclass-provider 通过 `<API_BASE>/qtcloud-course` 读取 `/courses` 与 `/lessons`（qtclass 不直读课程云桶）；写入面供内容维护使用。

## 技术栈

- Go 1.22+
- 纯标准库 `net/http`（增强 ServeMux），无外部依赖
- 当前使用内存存储，重启后数据丢失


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


## 测试

```bash
go test ./... -count=1 -cover
```
