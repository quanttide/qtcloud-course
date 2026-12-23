# TODO — qtcloud-course provider

可直接动手的细节，包内改动，有测试兜底。需与人对齐的事项见 [ROADMAP.md](ROADMAP.md)。

## 学年模型预发布（0.3.0 线）

预发布计划；正式发布范围与验收见 ROADMAP「[0.3.0] — 学年模型（正式发布计划）」。

### 0.3.0-alpha.1 — 模型与写面

- [x] 新增 `Level` 字典实体与存储（`levels` 表；初装 `大一 / 大二 / 大三 / 大四 / 研一 / 研二`）
- [x] `/levels` 写入面：GET / POST / PUT / DELETE 与调序；接入 admin 鉴权、ETag、审计
- [x] 护栏：`key` 唯一且不可改；删除/停用被课程引用时拒绝并返回引用课程；`Course.level` 写入改引用校验
- [x] `Course` 模型：删除 `difficulty` 字段与段位/难度枚举校验
- [x] 迁移脚本：存量 `level` 段位→学年映射、清 `difficulty`（dry-run 输出可核对）
- [x] 单测 / 集成测试：字典 CRUD、引用护栏、`Course.level` 引用校验、迁移脚本 dry-run
- [x] 文档：`docs/api-references/provider/*`、`src/provider/README.md` 同步

### 0.3.0-beta.1 — 生产数据演练与新课上架

- [x] 生产桶直接落字典初装 + 数据迁移（通识→大一、学科→大二、领域→大三、职业→大四）；清 `difficulty`；回读 `/courses` 校验（按用户指示直接生产编辑，跳过 staging）
- [x] 写入三门新课：`高级微观` / `高级宏观` / `高级计量`（`level: 研一`）；内容取自 `quanttide-course/docs/gallery`：高级计量写入 17 课时 / 51 场景 / 68 验收标准（51 场景级 + 17 课节级）与 9 章课程蓝图，微 / 宏先落课程卡与模块
- [x] `tests/fixtures/*.json` 同步（已核对：fixtures 无 `level` / `difficulty` 字段，无需改动）

### 0.3.0-rc.1 — 已跳过（按用户指示直接定版）

按用户指示 `0.3.0-beta.1` 后直接定版 `0.3.0` 正式版（2026-12-23）；`lite/v0.2.0`、`studio/v0.2.0`、`cli/v0.3.0` 同步学年字典并发正式版。

- [x] 生产备份与数据迁移（beta.1 阶段完成）；`/levels` 初装六项、存量课程 `level` 切学年、`difficulty` 清零
- [x] 验收：`go test ./...`、集成测试（`uv run pytest`）通过
- [x] 由用户定版 `0.3.0`（跳过 rc 直接正式发布）
- [ ] qtclass provider `0.6.0`（`/content` v4）与 lite `0.7.0` 同窗切换（转 qtclass 规划，另行推进）

### 暂不做

- 不预写 SDK：`quanttide-course-toolkit` 等课程云与课堂稳定后再写
