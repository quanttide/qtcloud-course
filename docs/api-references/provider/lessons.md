# Lesson 课时

课时实体与其子资源（场景、验收标准）。课时的需求（requirement）与意图（intent）是课时字段，随课时读写，不单设端点。

## 课时实体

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
