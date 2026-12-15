# qtcloud-course 测试

课程云端到端测试与测试夹具，使用 pytest（Python ≥ 3.12），配置见根目录 `pyproject.toml`。

## 目录

- `test_fixtures.py` — fixtures JSON 的字段、ID 唯一性与引用完整性校验。
- `test_provider.py` — 构建 Provider 二进制，起本地服务与身份云 mock，覆盖健康检查、读写鉴权、四资源 CRUD 与已移除路由 404。
- `test_cli.py` — 构建 CLI 二进制，对真实 Provider + 身份云 mock 跑通读写闭环。
- `test_studio.py` — Studio 桌面应用 GUI 自动化（Xvfb + 截图 + tesseract OCR + OpenCV 模板匹配；缺少工具时自动跳过）。
- `utils/gui.py` — GUI 测试辅助：Xvfb 启动、窗口查找、截图、OCR、模板匹配。
- `fixtures/` — 课程 / 课时 / 场景 / 班级等模拟数据。

## 运行

```bash
uv run pytest -q
```

按文件运行：

```bash
uv run pytest tests/test_provider.py -v
uv run pytest tests/test_cli.py -v
```
