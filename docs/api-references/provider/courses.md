# Course 课程

课程实体与课程级方案组装接口。课程的需求（requirement）与意图（intent）是课程字段，随课程实体读写，不单设端点。

## 课程实体

| 方法 | 路径 | 说明 |
|------|------|------|
| GET | `/courses` | 全部课程实体，按 ID 升序 |
| GET | `/courses/{id}` | 单课详情 |
| POST | `/courses` | 创建 |
| PUT | `/courses/{id}` | 更新 |
| DELETE | `/courses/{id}` | 删除 |

```json
{
  "title": "生产实习",
  "name": "production-internship",
  "level": "大四",
  "description": "走进真实业务",
  "online": true,
  "icon": "🏭",
  "badge": "生产实习 · 微型创业",
  "badgeClass": "capstone",
  "audience": "拿企业真实课题当毕业论文的大四学员",
  "modules": ["测评与记录", "提案", "贡献", "外部反馈"],
  "stages": [{ "id": "weeks", "name": "四周任务", "lessonIds": ["production-internship-first-tasks"] }]
}
```

`online` 是课堂货架上架开关：只有 `online: true` 的课程才下发到课堂（qtclass `/content`）；`false` 为未上架，仍在课程云与 Studio 目录可见。缺省 `false`。

展示与编排字段（qtclass 直接读取，不再维护侧车）：

- `level`：课程所属学年（学年字典 `Level` 的 key，初始有 大一 / 大二 / 大三 / 大四 / 研一 / 研二），写入须命中启用中的字典项，取值与顺序见 [levels.md](./levels.md)；空表示未指定学年；
- `icon` / `badge` / `badgeClass`：课堂与 Studio 课程卡的展示徽章；
- `audience` / `modules`：学员端画像与模块文案；
- `stages`：Studio 阶段编排 `{id, name, lessonIds}`，`lessonIds` 是课时挂载锚点；它不是课时顺序的正本，顺序只看课程蓝图。

课时不嵌在课程上：课时带 `courseId`，按课程取用 `GET /courses/{id}/lessons`。

## 课程蓝图 Blueprint

课程的结构层：章、章内课时顺序与挂载关系。蓝图不含例子名物，换例子一行不动；课时 ID 是挂载锚点。契约见课程域规格 alpha.4。

| 方法 | 路径 | 说明 |
|------|------|------|
| GET | `/courses/{courseId}/blueprint` | 课程蓝图 |
| PUT | `/courses/{courseId}/blueprint` | 更新课程蓝图（不存在则创建） |

```json
{
  "id": "cour-1",
  "chapters": [
    { "name": "第一章 为自己", "lessons": ["less-1", "less-2", "less-3", "less-4"] }
  ]
}
```

蓝图主键即 `courseId`；引用的课时必须存在且属于本课程，否则回 400。

**蓝图是课时顺序的唯一正本**：章的先后、章内课时的先后，摊平后就是 `GET /courses/{id}/lessons` 的顺序（章序在前、章内序在后）。改蓝图即调序，见 `provider/lessons`。

## 例子 Example

计划输入：贯穿作品的名物填空与课时标题，按版本给出。例子不是顶层资源，只作为计划输入存在；换例子只改这一层。

| 方法 | 路径 | 说明 |
|------|------|------|
| GET | `/courses/{courseId}/examples` | 例子版本清单 |
| GET | `/courses/{courseId}/examples/{version}` | 单个例子版本的填空 |
| PUT | `/courses/{courseId}/examples/{version}` | 写入例子版本（不存在则创建） |

```json
{
  "id": "cour-1:storefront",
  "courseId": "cour-1",
  "version": "storefront",
  "label": "门店中心版",
  "workForm": "门店主页、城市地图与后台系统",
  "lessons": {
    "less-2": {
      "title": "做出你的城市地图",
      "fills": [
        "壳＝城市地图（把多家门店主页聚合成一张地图）",
        "验收①的核心＝门店信息结构"
      ]
    }
  }
}
```

`lessons` 的键是课时 ID（与蓝图里的课时 ID 一致）。

## 计划组装 Plan

蓝图给出结构与验收文案，例子填入名物，组装出该课时的正式文本（标题 / 场景 / 验收标准）。组装机制已在实验室 provider 验证（`examples/quanttide-course-lab/src/provider`）：

- 课时需求与课时意图随课时进组装上下文：需求帮把握尺度，意图作判断依据（填空是否合意、改写是否走样照意图判断）；两者都不写进输出；
- 条数守恒：`scenes` 与 `criteria` 不增不减、不合并拆分，`checks` 随响应返回（如 `"5/5"`）；
- 槽位标注（"（××随例子）"）不得残留在输出里；
- 内存缓存：同一提示词（蓝图 + 需求/意图 + 例子填充分毫未变）重复组装免费；
- 组装走 OpenAI 兼容 `/chat/completions`，密钥取 `LLM_API_KEY`（缺省回退 `DEEPSEEK_API_KEY`），`LLM_BASE_URL` / `LLM_MODEL` 可换供应商，密钥未配置或上游失败回 502。

| 方法 | 路径 | 说明 |
|------|------|------|
| GET | `/courses/{courseId}/prompt/{example}/{lessonId}` | 组装提示词预览（`{"system":"...","user":"..."}`），不调用大模型、不花钱，调试用 |
| POST | `/courses/{courseId}/plans` | 生成计划（写需管理员）：请求体指定 `example` 与 `scope`（章名、课时 ID 或 `all`；课时 ID 即单课时调试组装）；同键已有计划则覆盖重生成，创建 201 / 覆盖 200 |
| GET | `/courses/{courseId}/plans` | 计划取回，可按 `example` 与 `scope` 过滤 |

生成请求：

```json
{ "example": "storefront", "scope": "第一章 为自己" }
```

计划响应：

```json
{
  "id": "cour-1:storefront:第一章 为自己",
  "courseId": "cour-1",
  "example": "storefront",
  "scope": "第一章 为自己",
  "lessons": [
    {
      "lessonId": "less-2",
      "title": "做出你的城市地图",
      "scenes": ["打开 WorkBuddy", "点开新链接，对比着看两眼"],
      "criteria": ["新版第一屏只有名字、一句话说明、一个开始按钮，门店信息结构与上一版完全一致"],
      "checks": { "scenes": "2/2", "criteria": "1/1" }
    }
  ]
}
```

计划是派生物，不反写蓝图；蓝图或例子改了就重生成，旧计划不作事实源。
