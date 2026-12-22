# Lesson 课时

课时实体与其子资源（场景、验收标准）。课时带教学层字段（契约见课程域规格 alpha.4）：

- `requirement` — 课时需求：一张卡片 `{title?, content}`，回答这一课要解决什么；
- `intent` — 课时意图：一张卡片，组装计划时的判断依据，不写进输出；
- `blueprint` — 课时蓝图：`{scenes[], criteria[], constraints[]}`，场景骨架与验收文案，含「（××随例子）」槽位，不含例子名物；
- `status` — 课时上架开关：`draft`（默认，未上架）/ `published`（上架）。只有 `published` 的课时才下发到课堂；修改时省略该字段保留原状态，传非法值回 400。

以上字段随课时实体读写，不单设端点。

展示投影字段（原 qtclass 侧车 lesson-display，现随课时实体读写）：

- `liteId` — 旧 Lite 深链使用的课时别名（空则用 `id`）；
- `description` / `kicker` / `phase` / `lede` / `tip` / `foot` — 课时页展示文案；
- `steps` — 课堂侧分步块结构（Lite 分步正文与复制块）；
- `type` / `duration` — 课时类型（阅读 / 视频）与时长文案，可缺省。

## 课时实体

课程的子资源；列表顺序取自**课程蓝图**：章序在前、章内序在后，摊平成一份课时顺序（蓝图见 `provider/courses`）。顺序只有一处实现，读取方不各自重排——课程页、课堂与 CLI 拿到的是同一份顺序。

- 课程没有蓝图：整门按 ID（自增 ID 按数值、slug 按字典序，建课时顺序即顺序）；
- 课时在蓝图里：按蓝图位置排；
- 课时不在蓝图里（新建未编排、或蓝图尚未收录）：排在蓝图课时之后，按 ID 兜底。

| 方法 | 路径 | 说明 |
|------|------|------|
| GET | `/lessons` | 全部课时（按课程分组，组内按蓝图摊平的顺序） |
| POST | `/lessons` | 创建（courseId 由请求体指定） |
| GET | `/lessons/{id}` | 详情 |
| PUT | `/lessons/{id}` | 更新 |
| DELETE | `/lessons/{id}` | 删除（连带该课时的场景与验收标准，失败整体回滚） |
| GET | `/courses/{courseId}/lessons` | 列出指定课程的课时（按本课蓝图摊平的顺序） |
| POST | `/courses/{courseId}/lessons` | 在指定课程下创建 |

调序就是改蓝图（`PUT /courses/{courseId}/blueprint`）：章的先后、章内课时的先后都写在那一个文档里，没有单独的调序接口。

```json
{
  "title": "复用：换个壳，又是新作品",
  "id": "less-2",
  "courseId": "cour-1",
  "content": "vibe-coding/lesson2-coffee-shop/index.html",
  "status": "published",
  "liteId": "lesson-2-coffee-shop",
  "description": "课时展示描述",
  "kicker": "AI编程 · 第 2 课",
  "phase": "第一章",
  "lede": "课时导语",
  "steps": [{ "num": 1, "title": "第一步", "do": "示例动作", "blocks": [] }],
  "tip": "提示",
  "foot": "收尾",
  "type": "阅读",
  "duration": "5 min",
  "requirement": { "content": "换个壳复用上一个作品的核心，再做一遍。" },
  "intent": { "content": "只换外壳、不动核心再做一遍，体会软件的核心被复用。" },
  "blueprint": {
    "scenes": ["打开 WorkBuddy", "点开新链接，对比着试（动作随例子）"],
    "criteria": ["新版第一屏只有名字、一句话说明、一个开始按钮，核心与上一版完全一致（核心随例子）"]
  }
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
| PUT | `/criteria/{id}` | 更新；显式给 `sceneId` 则移动归属（空串 = 课时级），目标场景不属于本课时回 400 `scene not in this lesson` |
| DELETE | `/criteria/{id}` | 删除 |
| GET | `/lessons/{lessonId}/criteria` | 列出指定课时的标准（含其下场景的） |
| POST | `/lessons/{lessonId}/criteria` | 创建课时级标准 |
| GET | `/scenes/{sceneId}/criteria` | 列出指定场景的标准 |
| POST | `/scenes/{sceneId}/criteria` | 创建场景级标准（自动回填所属课时） |

```json
{ "title": "会连接 Zed", "description": "Zed 已启动且主题配置生效" }
```
