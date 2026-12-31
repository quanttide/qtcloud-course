# 领域模型与研发循环

> 本文件是 `qtcloud-course` 领域模型与研发循环的正本，给开发者与 agent 用。产品意图与定位见 [产品介绍](../intro/index.md)，接口契约见 [Provider API 参考](../api-references/provider/index.md)，当前状态见 [STATUS.md](../../STATUS.md)。

## 术语与结构（待改 · 未落地）

> 目标设计的定案，尚未在代码里实施；现状看根 [STATUS.md](../../STATUS.md)，排期看根 [ROADMAP.md](../../ROADMAP.md)。落地后本节并入下文正文。

结构收成两层，词取自课程与教研语境：

- **课程层**：**课程目标（Goal）**＝原课程需求 + 课程意图，回答为什么开这门课、要解决什么、为什么这样教；**课程大纲（Outline）**＝原课程蓝图，章与章内课时顺序，仍是课时顺序的唯一正本。
- **课时层**：**课时目标（Goal）**＝原课时需求 + 课时意图；**课时大纲（Outline）**＝原课时蓝图，场景骨架、评分文案与约束；**环节（Section）**＝原场景，课时的子单元，带正文、视频、操作步骤、分支选项、做完怎么确认与救援方案；**评分细则（Rubric）**＝原验收标准，课时级总评或环节级分项，带分值（可空）与评分说明，便于对接考试评分。
- **加工层**：**案例（Case）**＝原例子，贯穿作品形态与名物填空，版本化，换案例不改大纲；**教案（LessonPlan）**＝原计划，备课产出的逐课时正式文本；动作词：组装 → 备课，提示词预览 → 备课预览。

| 现名 | 新名 | 英文 |
| :-- | :-- | :-- |
| 课程需求 + 课程意图 | 课程目标 | `goal` |
| 课时需求 + 课时意图 | 课时目标 | `goal` |
| 课程蓝图 | 课程大纲 | `outline` |
| 课时蓝图 | 课时大纲 | `lessonOutline` |
| 场景 | 环节 | `section` |
| 验收标准 | 评分细则 | `rubric` |
| 例子 | 案例 | `case` |
| 计划 | 教案 | `lessonPlan` |

连带改动面：`sceneId` → `sectionId`、`targetSceneId` → `targetSectionId`、`Scene.criteria` → `Section.rubricIds`；Studio 的「场景编辑器」「场景展示页」→「环节编辑器」「环节展示页」，评分细则归属叫「课时级总评、环节级分项」；下文「验收标准」一句里「学习云完成记录的 `criterion_id` 直指本实体 ID」不成立（学习云没有使用 `criterion_id`），落地时删去。

## 领域对象与关系

内容实体以 provider 为唯一事实源，Go 领域模型在 `src/provider/internal/domain/`（模型单一事实源在 `quanttide-course-toolkit` 的 `packages/go`，本包复用其 `Scene` / `Criterion` 等类型并在 `Course` / `Lesson` 上扩展教学层字段）。

- **课程（Course）**：教学单元，学员端目录直接展示课程。带 `title` / `name`（路由短名，全局唯一）/ `level`（学年字典 key）/ `description` / `online`（课堂货架上架开关，`true` 才下发到课堂，缺省 `false`），以及展示与编排元数据 `icon` / `badge` / `badgeClass` / `audience` / `modules` / `stages`（原 qtclass 侧车归位课程实体；`stages` 的 `lessonIds` 只是挂载锚点，不承担课时顺序）。
- **课时（Lesson）**：教学内容的最小组织单元，带 `courseId` 归属课程，不嵌在课程实体里；`title` 全局唯一。带 `content`（课件路径）、`status`（课时上架开关：`draft` 默认 / `published`，只有 `published` 才下发到课堂），以及展示投影字段 `liteId` / `description` / `kicker` / `phase` / `lede` / `steps` / `tip` / `foot` / `type` / `duration`（原 qtclass 侧车归位课时实体）。
- **场景（Scene）**：课时的子资源，互动课时的基本单元。带正文、`videoUrl`、`steps`（操作步骤）、`choices`（分支选项，指向 `targetSceneId`）、`verifyTip`（验证方式，学员端显示为「做完怎么确认」）、`fallback`（救援方案）与 `criteria`（关联的验收标准 ID 列表）；`slug` 由服务端按标题生成。
- **验收标准（Criterion）**：课程研发阶段定义的原子验收单元，也是跨领域对接源（学习云完成记录的 `criterion_id` 直指本实体 ID）；`title` 全局唯一。两级归属：`sceneId` 为空即课时级（总验收），否则是场景级（每步判定）。归属可移动（只改 `sceneId`，不改标准 ID 与已有引用，目标场景须属于本课时）。
- **学年字典（Level）**：课程层级的取值与顺序由后台维护，不写死代码。字典项含 `key`（唯一且不可改，`id` 与它同值）、`label?`（缺省展示 `key`）、`sortOrder`、`enabled?`；初装 `大一 → 大二 → 大三 → 大四 → 研一 → 研二`。`Course.level` 写入须命中启用中的字典项，空表示未指定学年；被课程引用的字典项不能删除或停用。

关系：**课程 → 课时 → 场景 / 验收标准**。课程与课时删除时连带下属内容（整体回滚）；课时级验收标准不挂在课时对象上，按 `lessonId` 查（`sceneId` 为空）。

### 教学层信息

教学层承载课程研发的判断与骨架，全部是所属实体上的可选信息，随实体读写，不单设端点：

- **课程需求 `requirement` / 课程意图 `intent`**（课程字段）：卡片列表，每张卡片 `{title?, content}`；`content` 是正文本身，完整送入计划组装的上下文；意图是组装时的判断依据，不写进输出。
- **课时需求 `requirement` / 课时意图 `intent`**（课时字段）：各一张卡片 `{title?, content}`。
- **课时蓝图 `blueprint`**（课时字段）：`{scenes[], criteria[], constraints?}`，场景骨架与验收文案，可含「（××随例子）」槽位，不含例子名物。
- **课程蓝图（Blueprint）**：独立文档，主键即 `courseId`，`chapters[{name, lessons[]}]` 只存章与章内课时 ID，不复制课时数据。**蓝图是课时顺序的唯一正本**：章序在前、章内序在后摊平，就是 `GET /courses/{id}/lessons` 的顺序；蓝图未列出的课时排末尾、按 ID 兜底；改蓝图即调序。
- **例子版本（Example）**：计划输入，`{id, courseId, version, label, workForm, lessons{课时 ID: {title?, fills[]}}}`；换例子只改这一层，不反写蓝图。
- **计划（Plan）**：课程蓝图与例子版本经大模型组装出的正式文本（逐课时的标题、场景、验收标准与条数核对 `checks`），是派生物，不反写蓝图；同 `example` + `scope` 覆盖重生成，蓝图或例子改了要重新生成，旧计划不作事实源。组装上下文带课时需求与意图作判断依据、不写进输出；条数守恒；槽位标注不得残留；同一提示词命中内存缓存。
- **提示词预览**：按蓝图 + 例子 + 需求/意图生成组装提示词，不调用大模型、不产生费用。

## 研发循环

课程云把这条循环放在一处承载：

1. **需求**：多由产业界提出，是零散的反馈，常常不绑定某门课；可单独收着，聚成「出一门新课」或「补一个课时」。
2. **事例**：教师与助教真跑一遍留下的教学案例记录（谁跑的、跑了什么、卡在哪、怎么成的）；既能补进已有课时，也能撑起一门新课。
3. **蓝图判断**：把「为什么这样教」的判断写成课程蓝图（章与章内课时结构）与课时蓝图（场景骨架、验收文案、约束）。
4. **课程与课时结晶**：配上分步场景与可判定的验收标准，把原料变成可照着教的课程内容。
5. **上架**：课程 `online` 与课时 `status=published` 才下发到课堂；关闭上架仍保留在课程云与 Studio 目录。
6. **反馈回流**：课堂与学习云带回的实测反馈、外界使用后的反馈，成为下一轮原料。

现状如实说一句：系统里已为需求留了承载位置（课程/课时的需求与意图字段），但需求与事例这两股原料尚未被有效管理起来；不据此虚构能力。

## 端位与边界

| 端 | 目录 | 职责 |
| --- | --- | --- |
| provider | `src/provider` | 领域实体与 HTTP API，课程内容正本；存储经 `QTCLOUD_COURSE_STORE` 选 `memory`（默认，测试/开发）或 `oss`（生产，每表一个 `{table}.json` 快照对象） |
| studio | `src/studio` | 课程内容编辑台（Flutter）：通过 Provider API 维护课程、课时、场景、验收标准与教学层 |
| lite | `src/lite` | 课程站（React + Vite）：课程清单 → 课程页 → 课时页；教师备课展示与学员看课 |
| site | `src/site` | 宣传站（React + Vite）：一句话、一张结构图、一个入口 |
| cli | `src/cli` | 命令行（Rust）：AI 与自动化的读写入口，资源名固定单数 |

- **下游课堂**：qtclass 通过 `<API_BASE>/qtcloud-course` 读 `/courses`、`/lessons`、`/levels`（不直读课程云桶）；课堂只下发 `online=true` 的课程与 `status=published` 的课时。展示层组装（目录卡片、播放器 segments 等）属应用侧职责，课程云只出内容实体。
- **量潮课堂（qtclass）与学习云**：上课与班级学习在它们那边；课程云只做课程研发与课程内容的正本，不做课堂、不做通用教学管理、不卖现成课。
- **身份云（qtcloud-auth）**：提供登录身份与管理员令牌。Provider 写入面（POST / PUT / DELETE）须带 `Authorization: Bearer <token>`，经 qtcloud-auth `/userinfo` 核对 `role=admin`；GET 公开；读写响应带表快照 `ETag`，PUT 可带 `If-Match` 回 412 护栏。课程云不保存账号。
- **评审**：课程云不做评审，也不替别的域记它们的事。

## 相关文档

- [界面行为契约总览](ui/index.md)
- [Studio 视觉设计规范](studio.md)
- [Provider API 参考](../api-references/provider/index.md)（[courses](../api-references/provider/courses.md) · [lessons](../api-references/provider/lessons.md) · [levels](../api-references/provider/levels.md)）
