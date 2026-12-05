# qtcloud-course CLI

课程开发命令行工具。CLI 是 Studio 的验证层（Verification Layer）——每个 Studio 功能进入 Flutter UI 开发前，先用 CLI 验证生产流程是否跑通。

## 安装

```bash
cargo install --path .
```

## 用法

### 生成课程蓝图

```bash
# 输出 Markdown 格式
qtcloud-course course <topic>

# 输出结构化 JSON（兼容 Studio 导入格式）
qtcloud-course course <topic> --format json --output-path blueprint.json

# 传入原始资料作为上下文
qtcloud-course course <topic> --input-path /path/to/materials.md
```

### 校验课程 JSON

```bash
qtcloud-course validate blueprint.json
```

### 读写课程服务（`api`）

CLI 是 Studio 的验证层：内容实体的读写都走课程服务（provider），改完以服务端返回值为准。

```bash
# 看：课程 → 课时 → 场景 → 验收标准
qtcloud-course api courses
qtcloud-course api lessons vibe-creating
qtcloud-course api scenes vibe-creating-lesson1-hello-world
qtcloud-course api criteria vibe-creating-lesson1-hello-world

# 单个实体（course / lesson / scene / criterion）
qtcloud-course api get lesson vibe-creating-lesson1-hello-world

# 更新：拿完整实体改 JSON 再整体 PUT，打印服务端保存后的结果
qtcloud-course api get lesson vibe-creating-lesson1-hello-world > lesson.json
# 编辑 lesson.json 后
qtcloud-course api put lesson vibe-creating-lesson1-hello-world lesson.json

# 删除
qtcloud-course api delete course .git
```

课时 ID 规律：`<课程目录>-<课时目录>`（如 `vibe-creating-lesson1-hello-world`、`vibe-coding-lesson1-setup`）。

### 快速验证管线

```bash
# 蓝图 → 预览 → 推到课程服务 → 读回核对
qtcloud-course lesson blueprint --from materials.md --to lesson.json
qtcloud-course lesson preview --from lesson.json --to lesson.html
qtcloud-course api get lesson <id> > before.json
```

## 环境变量

| 变量 | 说明 | 默认值 |
|------|------|--------|
| `QTCLOUD_API_BASE_URL` | 课程服务地址（生产：`https://qtcloudrse-prod-lsqdodhmqh.cn-hangzhou.fcapp.run`） | `http://localhost:8080` |
| `LLM_API_KEY` | DeepSeek API 密钥 | 必填（course 子命令） |
| `LLM_MODEL` | LLM 模型名 | `deepseek-v4-flash` |
| `LLM_BASE_URL` | LLM API 地址 | `https://api.deepseek.com` |

## 开发

### 运行测试

```bash
# Rust 单元测试 + 集成测试（mock TCP server）
cargo test

# 配合 Provider 的 Python 集成测试（从项目根目录）
cd ../../..
uv run pytest tests/test_cli.py -v
```
