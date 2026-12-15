# qtcloud-course CLI

量潮课程云命令行工具：读写课程服务（provider）的课程 / 课时 / 场景 / 验收标准。资源名固定单数：`course` / `lesson` / `scene` / `criterion`。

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

## 开发

```bash
# Rust 单元测试 + 集成测试（mock TCP server）
cargo test

# 端到端：真实 CLI 对真实 Provider + 身份云 mock（从项目根目录）
cd ../../..
uv run pytest tests/test_cli.py -v
```
