# qtcloud-course 测试

课程云端到端测试与测试夹具，使用 pytest（Python ≥ 3.12），配置见根目录 `pyproject.toml`。

## 目录

- `test_fixtures.py` — fixtures JSON 的字段、ID 唯一性与引用完整性校验。
- `test_provider.py` — 构建 Provider 二进制，起本地服务与身份云 mock，覆盖健康检查、读写鉴权、四资源 CRUD 与已移除路由 404。
- `test_cli.py` — 构建 CLI 二进制，对真实 Provider + 身份云 mock 跑通读写闭环。
- `test_studio.py` — Studio 桌面应用 GUI 端到端测试：起本地 Provider 并注入四资源数据，验证首页 / 课程详情 / 课时工作区真的读到后台数据（Xvfb + 截图 + tesseract OCR + OpenCV 模板匹配；缺少工具时自动跳过）。
- `utils/gui.py` — GUI 测试辅助：Xvfb 启动、窗口查找、截图、OCR、模板匹配。
- `fixtures/` — 课程 / 课时 / 场景 / 班级等模拟数据。

## test_studio.py 的测试逻辑

Studio 是课程云四资源（课程 / 课时 / 场景 / 验收标准）编辑台。端到端测试用真实 Provider
担保「Studio 读得到后台数据」：不 mock 接口，直接验证四类资源从 Provider 读出并渲染。

1. **起本地 Provider**：`go build` 出 Provider 二进制，在本地空闲端口起内存存储服务 +
   身份云 mock，通过写入 API 注入 1 门课程 / 1 个课时 / 1 个场景 / 1 条验收标准
   （`端到端课程` / `端到端课时` / `端到端场景` / `端到端验收标准`）。
2. **编译与启动**：用 
   `flutter build linux --release --dart-define=QTCLOUD_COURSE_API_BASE_URL=http://127.0.0.1:<端口>`
   构建（基址或源码变化才重编，失败则跳过），在 Xvfb `:99` 里启动，按窗口标题
   `量潮课程云` 找窗口，等首页渲染。
3. **取图与识别**：ImageMagick `import` 截图 → tesseract `chi_sim` OCR 出文字与坐标
   （`ocr_tsv` 给 bounding box）；异步加载用轮询 OCR 等待关键字出现。
4. **按坐标验布局，不只看词出现**：
   - 顶栏有品牌名与右侧 `管理员登录`；
   - 课程首页有 `课程工作室` / `创建课程`，并显示 Provider 注入的课程与介绍。
5. **按文字点，不靠死坐标**：OCR 找到含目标文字的那一行 → 点其中心（`xdotool` 窗口相对坐标）
   → 再截图 OCR 对比，确认页面真的变了。找不到文字就 `skip`，不硬失败。
6. **三条路径**：
   - 登录页：点 `管理员登录` → 出现 `账号` / `密码` / `登录` → 点左上角返回回到课程首页；
   - 新建课程：点 `创建课程` → 出现 `课程标题` / `路由短名` / `学年` / `保存课程` / `取消新建`
     → 点 `取消新建` 回到课程首页；
   - **后台数据贯穿**：点课程 → 课程详情出现 `课时目录` 与注入课时 → 点课时 → 课时工作区
     出现注入场景，滚动后出现注入的验收标准与判定规则。
7. **模板匹配可用性**：把 `创建课程` 按钮按 OCR 框裁成模板，在新截图里 `matchTemplate`
   重新定位，确认这套定位法对当前 UI 仍有效。
8. **进程收尾**：另起 `:100` 启动一次，`terminate` 后确认进程退出、无残留。

覆盖的界面事实与 `docs/api-references/studio/` 规格书对齐：改界面时同步改这里的关键字、
布局阈值与入口路径断言，否则端到端测试会先红。

## 这个 scope 的特殊文件

- [README.md](README.md)（本页）— 目录、测试逻辑与跑法
- [CHANGELOG.md](CHANGELOG.md) — 验收套件变更与发布证据
- [CONTRIBUTING.md](CONTRIBUTING.md) — 验收维护规则与 tests 发布闸门
- 现状（当前版本、tag、发布与回读）只看根 [STATUS.md](../STATUS.md)；长期固定规则看根 [CONTRIBUTING.md](../CONTRIBUTING.md)；AI 维护特殊文件的规则看根 [AGENTS.md](../AGENTS.md)
- 规划正本在 provider plan（根 `CHANGELOG.md` 的迁移条目列出 root / lite / cli / studio / provider / site；tests 未在其中，状态未核实），本目录不设 `ROADMAP.md` / `TODO.md`

## 运行

```bash
uv run pytest -q
```

按文件运行：

```bash
uv run pytest tests/test_provider.py -v
uv run pytest tests/test_cli.py -v
```
