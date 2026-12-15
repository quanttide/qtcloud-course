# Provider API 参考

qtcloud-course provider 的 HTTP 接口清单。单一路由面的内容资源接口：服务端只出内容实体，不做前端视图适配——展示层组装（目录卡片、播放器 segments 等）属应用侧职责（见 qtclass `src/provider`）。

实现位于 `src/provider`，路由组装见 `cmd/server/main.go`。

## 通用约定

- 请求与响应均为 JSON；创建成功返回 201，删除成功返回 204；
- 错误响应统一为 `{"error":"..."}`，状态码含义：400 参数非法或引用不存在、401 未登录/凭据无效、403 非管理员、404 资源不存在、409 名称冲突、412 ETag 过期、502 身份云不可用；
- **写入面需管理员**：POST / PUT / DELETE 须带 `Authorization: Bearer <token>`，经 qtcloud-auth 核对且 `role=admin`；GET 读接口公开；
- **ETag**：读/写响应带 `ETag`（背后整份表对象的 SHA-256）；PUT 可带 `If-Match`，过期回 412，不带则直接覆盖；
- **外键校验**：Lesson 的 `courseId` 必填且课程存在；Scene 的 `lessonId` 必存在；Criterion `title` 全局唯一；
- 存储经 `QTCLOUD_COURSE_STORE` 选择：`memory`（默认，测试用）或 `oss`（生产，每表一个对象）；
- 场景的 `slug` 由服务端在创建时依据标题自动生成，无需传入；
- 名称唯一性约束：Course 的 `name`、Lesson 的 `title`、Criterion 的 `title` 均全局唯一，重复创建返回 409；
- 顺序约定：课程与课时列表按 ID 升序（自增 ID 按数值、固定 slug 按字典序），背景见 toolkit `packages/go/pkg/course.go`。

## Course 课程

| 方法 | 路径 | 说明 |
|------|------|------|
| GET | `/courses` | 全部课程实体，按 ID 升序 |
| GET | `/courses/{id}` | 单课详情 |
| POST | `/courses` | 创建 |
| PUT | `/courses/{id}` | 更新 |
| DELETE | `/courses/{id}` | 删除 |

```json
{ "title": "生产实习", "name": "prod", "level": "职业", "description": "走进真实业务" }
```

课时不嵌在课程上：课时带 `courseId`，按课程取用 `GET /courses/{id}/lessons`。

## Lesson 课时

课程的子资源；列表按 ID 升序（自增 ID 按数值，建课时顺序即顺序）。

| 方法 | 路径 | 说明 |
|------|------|------|
| GET | `/lessons` | 全部课时 |
| POST | `/lessons` | 创建（courseId 由请求体指定） |
| GET | `/lessons/{id}` | 详情 |
| PUT | `/lessons/{id}` | 更新 |
| DELETE | `/lessons/{id}` | 删除 |
| GET | `/courses/{courseId}/lessons` | 列出指定课程的课时 |
| POST | `/courses/{courseId}/lessons` | 在指定课程下创建 |

```json
{
  "title": "创立故事",
  "id": "less-1",
  "courseId": "prod",
  "content": "prod/lesson1-story/index.html"
}
```

课时级验收标准不挂在课时上：按 `lessonId` 查 Criterion（`sceneId` 为空即课时级）。

## Scene 场景

课时的子资源。

| 方法 | 路径 | 说明 |
|------|------|------|
| GET | `/scenes/{id}` | 详情 |
| PUT | `/scenes/{id}` | 更新 |
| DELETE | `/scenes/{id}` | 删除 |
| GET | `/lessons/{lessonId}/scenes` | 列出指定课时的场景 |
| POST | `/lessons/{lessonId}/scenes` | 在指定课时下创建 |

```json
{
  "title": "场景一",
  "videoUrl": "https://cdn.example.com/intro.mp4",
  "verifyTip": "确认 Zed 已启动",
  "steps": [ { "order": 1, "content": "打开终端" } ],
  "choices": [ { "label": "继续", "targetSceneId": "scen-2" } ],
  "criteria": ["cri-1"]
}
```

## Criterion 验收标准

课程研发阶段定义的原子验收单元，跨领域对接源（学习云注册时快照归档）。两级挂载：课时级（总验收）与场景级（每步判定）；唯一性由服务端 ID 保证，全局清单供快照注册管道拉取。

| 方法 | 路径 | 说明 |
|------|------|------|
| GET | `/criteria` | 全局清单（快照注册管道的数据源） |
| GET | `/criteria/{id}` | 详情 |
| PUT | `/criteria/{id}` | 更新 |
| DELETE | `/criteria/{id}` | 删除 |
| GET | `/lessons/{lessonId}/criteria` | 列出指定课时的标准（含其下场景的） |
| POST | `/lessons/{lessonId}/criteria` | 创建课时级标准 |
| GET | `/scenes/{sceneId}/criteria` | 列出指定场景的标准 |
| POST | `/scenes/{sceneId}/criteria` | 创建场景级标准（自动回填所属课时） |

```json
{ "title": "会连接 Zed", "description": "Zed 已启动且主题配置生效" }
```

## 辅助接口

| 方法 | 路径 | 说明 |
|------|------|------|
| GET | `/healthz` | 健康检查 |
