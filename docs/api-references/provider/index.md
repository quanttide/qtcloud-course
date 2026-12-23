# Provider API 参考

qtcloud-course provider 的 HTTP 接口清单，按资源分组：

| 文档 | 内容 |
|------|------|
| [courses.md](./courses.md) | 课程实体、课程蓝图与计划组装（方案） |
| [lessons.md](./lessons.md) | 课时实体、场景与验收标准 |
| [levels.md](./levels.md) | 学年字典（课程层级取值与顺序） |

单一路由面的内容资源接口：服务端只出内容实体，不做前端视图适配——展示层组装（目录卡片、播放器 segments 等）属应用侧职责（见 qtclass `src/provider`）。

实现位于 `src/provider`，路由组装见 `cmd/server/main.go`。

## 通用约定

- 请求与响应均为 JSON；创建成功返回 201，删除成功返回 204；
- 错误响应统一为 `{"error":"..."}`，状态码含义：400 参数非法或引用不存在、401 未登录/凭据无效、403 非管理员、404 资源不存在、409 名称冲突、412 ETag 过期、502 上游不可用；
- **写入面需管理员**：POST / PUT / DELETE 须带 `Authorization: Bearer <token>`，经 qtcloud-auth 核对且 `role=admin`；GET 读接口公开；
- **ETag**：读/写响应带 `ETag`（背后整份表对象的 SHA-256）；PUT 可带 `If-Match`，过期回 412，不带则直接覆盖；
- **外键校验**：Lesson 的 `courseId` 必填且课程存在；Scene 的 `lessonId` 必存在；Blueprint 引用的课时必须存在且属于本课程；Criterion `title` 全局唯一；
- 存储经 `QTCLOUD_COURSE_STORE` 选择：`memory`（默认，测试用）或 `oss`（生产，每表一个对象）；
- 场景的 `slug` 由服务端在创建时依据标题自动生成，无需传入；
- 名称唯一性约束：Course 的 `name`、Lesson 的 `title`、Criterion 的 `title` 均全局唯一，重复创建返回 409；
- 顺序约定：课程列表按 ID 升序（自增 ID 按数值、固定 slug 按字典序）；课时顺序取自课程蓝图（章序 → 章内序，摊平成列表序），蓝图未列出的课时排末尾、按 ID 兜底，见 `provider/lessons`；
- 计划组装端点依赖大模型：密钥未配置时组装回 502，读接口与提示词预览不受影响。

## 辅助接口

| 方法 | 路径 | 说明 |
|------|------|------|
| GET | `/healthz` | 健康检查 |
