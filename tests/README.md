# qtcloud-course 测试

课程云端到端测试与测试夹具，使用 pytest（Python ≥ 3.12），配置见根目录 `pyproject.toml`。

## 目录

- `test_fixtures.py` — fixtures JSON 的字段、ID 唯一性与引用完整性校验。
- `test_provider.py` — 构建 Provider 二进制，起本地服务与身份云 mock，覆盖健康检查、读写鉴权、四资源 CRUD 与已移除路由 404。
- `test_cli.py` — 构建 CLI 二进制，对真实 Provider + 身份云 mock 跑通读写闭环。
- `test_studio.py` — Studio 桌面应用 GUI 自动化（Xvfb + 截图 + tesseract OCR + OpenCV 模板匹配；缺少工具时自动跳过）。
- `utils/gui.py` — GUI 测试辅助：Xvfb 启动、窗口查找、截图、OCR、模板匹配。
- `fixtures/` — 课程 / 课时 / 场景 / 班级等模拟数据。

## test_studio.py 的测试逻辑

Studio 是课程云四资源（课程 / 课时 / 场景 / 验收标准）编辑台。端到端测试不改数据，
只验证主界面骨架与两条入口路径；release 版默认连不上后端，页面停在只读空态，正好当基线。

1. **编译与启动**：`flutter build linux --release` 出二进制（缺二进制才编译，失败则全部跳过），
   在 Xvfb `:99` 里启动，按窗口标题 `量潮课程云` 找窗口，等首帧渲染。
2. **取图与识别**：ImageMagick `import` 截图 → tesseract `chi_sim` OCR 出文字与坐标
   （`ocr_tsv` 给 bounding box）。
3. **按坐标验布局，不只看词出现**：
   - 顶栏（高 12% 以内）有标题 `量潮课程云`，右侧（过中线）有 `管理员登录`；
   - 左栏（宽 30% 以内）有 `新建课程` 入口（课时搜索框与课时条目在课程展开后出现）；
   - 右区显示空白待选提示 `从左侧选择课程…`。
4. **按文字点，不靠死坐标**：OCR 找到含目标文字的那一行 → 点其中心（`xdotool` 窗口相对坐标）
   → 再截图 OCR 对比，确认页面真的变了。找不到文字就 `skip`，不硬失败。
5. **两条入口路径**：
   - 点 `管理员登录` → 登录页出现 `账号` / `密码` / `登录` → 点左上角返回回到主界面；
   - 点 `新建课程` → 右区出现 `课程标题` / `路由短名` / `所属段` / `保存课程` / `取消新建`
     → 点 `取消新建` 回到空白待选。
6. **模板匹配可用性**：把 `新建课程` 按钮按 OCR 框裁成模板，在新截图里 `matchTemplate`
   重新定位，确认这套定位法对当前 UI 仍有效。
7. **进程收尾**：另起 `:100` 启动一次，`terminate` 后确认进程退出、无残留。

覆盖的界面事实与 `docs/api-references/studio.md` 规格书对齐：改界面时同步改这里的关键字、
布局阈值与入口路径断言，否则端到端测试会先红。

## 运行

```bash
uv run pytest -q
```

按文件运行：

```bash
uv run pytest tests/test_provider.py -v
uv run pytest tests/test_cli.py -v
```
