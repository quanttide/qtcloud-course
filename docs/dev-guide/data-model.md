# 数据模型

层级：Course → Lesson → Scene（课程树三级，Criterion 挂载在课时或场景上）

> 注：Provider API 已裁剪为 Course / Lesson / Scene / Criterion 四资源。Studio 本地模型中的 Program / Phase 仅用于旧数据兼容，服务端不再提供。
> 字段的单一事实源是 toolkit `packages/go/pkg/course.go`，本表与其保持一致。

## JSON 字段对照

### Course

| 字段 | 类型 | 说明 |
|------|------|------|
| id | String | 唯一标识（UUID；种子的固定 slug ID 亦在此列） |
| title | String | 课程名，卡片标题与课程页页眉用 |
| name | String | 路由短名，站内地址 `/courses/<name>` |
| level | String | 课程所属段：通识 / 学科 / 领域 / 职业 |
| description | String | 课程介绍 |

课时不写在课程上：库里 lessons 带 `courseId`，课程按外键取（`GET /courses/{id}/lessons`）。

### Lesson

| 字段 | 类型 | 说明 |
|------|------|------|
| title | String | 课时标题 |
| id | String | 课程服务里的课时 ID；只有结构化正文的课时才有 |
| courseId | String | 所属课程的 ID（库里的外键） |
| content | String | 课件路径，相对课程仓的 profile 目录 |

### Scene

| 字段 | 类型 | 说明 |
|------|------|------|
| id | String | 唯一标识 |
| lessonId | String | 所属课时 |
| title | String | 场景标题 |
| slug | String | 语义标识（创建时按标题自动生成） |
| videoUrl | String | 本段视频地址（图文场景为空） |
| body | String | 场景正文（Markdown；视频场景留空） |
| steps | List\<Step\> | 操作步骤列表 |
| verifyTip | String | 验证方式 |
| fallback | Fallback | 做不下去时的救援方案（`{title, description}`） |
| choices | List\<Choice\> | 分支选项（空数组表示终结） |
| sortOrder | int | 场景顺序 |
| criteria | List\<String\> | 引用的本场景完成判定标准 |

### Criterion

| 字段 | 类型 | 说明 |
|------|------|------|
| id | String | 唯一标识，学习云同源直连 |
| lessonId | String | 所属课时 |
| sceneId | String | 所属场景（场景级验收标准；空表示课时级） |
| title | String | 标准名称（人类可读，用于展示与检索） |
| description | String | 判定规则（什么算做对） |

### Step

| 字段 | 类型 | 说明 |
|------|------|------|
| order | int | 步骤序号 |
| content | String | 步骤内容 |

### Choice

| 字段 | 类型 | 说明 |
|------|------|------|
| label | String | 选项标签 |
| targetSceneId | String | 跳转场景 ID |

## 顺序约定

Course 与 Lesson 不带排序字段：列表按 ID 升序返回（自增 ID 按数值、固定 slug ID 按字典序），建课/建课时顺序即顺序。Scene 仍带 `sortOrder`，由写入方给定。
