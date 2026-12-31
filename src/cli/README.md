# qtcloud-course CLI

量潮课程云命令行工具：读写课程服务（provider）的课程 / 课时 / 场景 / 验收标准与学年字典，以及课程蓝图、例子版本、计划组装与课时教学层字段。资源名固定单数：`course` / `lesson` / `scene` / `criterion` / `level`。

## 安装

```bash
cargo install --path .
```

## 用法

每个资源组提供 `list` / `get` / `create` / `update` / `delete` 五个子命令，模型与路径来自 `quanttide-course` 标准库，改完以服务端返回值为准。

```bash
# 读清单：课程 → 课时 → 场景 → 验收标准
qtcloud-course course list
qtcloud-course lesson list vibe-creating
qtcloud-course scene list vibe-creating-lesson1-hello-world
qtcloud-course criterion list vibe-creating-lesson1-hello-world

# 单个实体
qtcloud-course lesson get vibe-creating-lesson1-hello-world

# 新建（文件为实体 JSON，父级由参数指定）
qtcloud-course lesson create vibe-creating lesson.json

# 更新：拿完整实体改 JSON 再整体 PUT，打印服务端保存后的结果
qtcloud-course lesson get vibe-creating-lesson1-hello-world > lesson.json
# 编辑 lesson.json 后
qtcloud-course lesson update vibe-creating-lesson1-hello-world lesson.json

# 删除
qtcloud-course course delete .git
```

### 学年字典（`level`）

学年字典由后台维护（初始 `大一 → 大二 → 大三 → 大四 → 研一 → 研二`，读写 `/levels`），课程 `level` 存字典 key；学年字典项含 `key`（唯一且不可改）/ `label?` / `sortOrder` / `enabled?`。写入需管理员：

```bash
qtcloud-course level list
qtcloud-course level get 研一
qtcloud-course level create level.json
qtcloud-course level update 研一 level.json
qtcloud-course level delete 研三
```

字典护栏：`key` 唯一且不可改；被课程引用的字典项不能删除或停用（拒绝时返回引用课程）；课程写入校验 `level` 必须命中启用中的字典项。

### 三级命令（方案组装与课时教学层字段）

与 provider 最新实现配套：`course` 下挂蓝图 / 例子 / 计划 / 提示词预览，`lesson` 下挂需求 / 意图 / 蓝图三个字段。

```bash
# 课程蓝图（GET / PUT，PUT 不存在则创建）
qtcloud-course course blueprint get vibe-coding
qtcloud-course course blueprint update vibe-coding blueprint.json

# 例子版本（GET / PUT，换例子只改这一层）
qtcloud-course course example list vibe-coding
qtcloud-course course example get vibe-coding storefront
qtcloud-course course example update vibe-coding storefront example.json

# 计划：组装（写需管理员，同键覆盖）与取回（可按 example / scope 过滤）
qtcloud-course course plan create vibe-coding storefront "第一章 为自己"
qtcloud-course course plan list vibe-coding --example storefront --scope all

# 提示词预览（不调用大模型，读公开）
qtcloud-course course prompt get vibe-coding storefront less-1

# 课时教学层字段：先取整条课时再替换字段整体 PUT（update 需管理员）
qtcloud-course lesson requirement get less-1
qtcloud-course lesson requirement update less-1 requirement.json
qtcloud-course lesson intent get less-1
qtcloud-course lesson blueprint get less-1
qtcloud-course lesson blueprint update less-1 blueprint.json
```

课时字段命令的 `update` 会先拉取整条课时，只替换目标字段后整体 PUT，并打印服务端保存后的完整课时。字段值是 JSON：`requirement` / `intent` 为卡片（`{"title?,content"}`），`blueprint` 为 `{"scenes", "criteria", "constraints?"}`；传 `null` 则移除该字段。

课时 ID 规律：`<课程目录>-<课时目录>`（如 `vibe-creating-lesson1-hello-world`、`vibe-coding-lesson1-setup`）。

## 鉴权

`list` / `get` 读公开，不用登录；`create` / `update` / `delete` 是写操作，要带管理员令牌：

- 令牌从身份云共享凭据文件按地址取：`~/.config/quanttide/credentials.json`，`QTCLOUD_CREDENTIALS` 可改路径
- 令牌所属身份云地址用 `--auth` 或 `QTCLOUD_COURSE_AUTH_URL` 指定，默认 `https://api.quanttide.com/qtcloud-auth`，须与 `qtcloud-auth login` 时一致
- 取不到令牌直接报错，不静默降级成匿名写入

## 环境变量

| 变量 | 说明 | 默认值 |
|------|------|--------|
| `QTCLOUD_API_BASE_URL` | 课程服务地址（生产：`https://api.quanttide.com/qtcloud-course`） | `http://localhost:8080` |
| `QTCLOUD_COURSE_AUTH_URL` | 令牌所属身份云地址 | `https://api.quanttide.com/qtcloud-auth` |
| `QTCLOUD_CREDENTIALS` | 共享凭据文件路径 | `~/.config/quanttide/credentials.json` |

## 文档与规划

- 仓库入口：[README](../../README.md) · AI 特殊文件规则 [AGENTS.md](../../AGENTS.md) · 现状 [STATUS.md](../../STATUS.md) · 固定规则 [CONTRIBUTING.md](../../CONTRIBUTING.md)
- 本端变更历史：[CHANGELOG.md](CHANGELOG.md)
- 规划正本为根 [ROADMAP.md](../../ROADMAP.md)；本目录不设 `ROADMAP.md` / `TODO.md`

## 开发

```bash
# Rust 单元测试 + 集成测试（mock TCP server）
cargo test

# 端到端：真实 CLI 对真实 Provider + 身份云 mock（从项目根目录）
cd ../../..
uv run pytest tests/test_cli.py -v
```
