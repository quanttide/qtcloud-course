# 验收维护规则（qtcloud-course tests）

本文件放 `tests/` 长期适用的维护规则：验收怎么分、怎么写、怎么跑、怎么发版本。产品与工程固定规则仍在仓根 [CONTRIBUTING.md](../CONTRIBUTING.md)；AI 维护特殊文件的规则见仓根 [AGENTS.md](../AGENTS.md)。

## 1. 这个 scope 只验跨端

`tests` 验的是跨组件、跨 scope 的端到端与契约：Provider HTTP API 端到端、CLI 对真实 Provider + 身份云 mock 的读写闭环、Studio 桌面端 GUI 读后台数据的链路，以及 fixtures 数据的字段、ID 唯一性与引用完整性校验。单个 scope 的单元与组件测试留在原目录（`src/provider`、`src/lite`、`src/site`、`src/studio`、`src/cli`），不搬到这里，也不在这里重写一份。

被测链路必须是真的：真 Provider 二进制、真 CLI 二进制、真 Studio 构建；身份云可以替身（mock），但业务结果只能来自被测组件本身，不用 mock 顶替 Provider。

## 2. 主 scope 是 Python 项目

仓库根 [pyproject.toml](../pyproject.toml) 是把主 scope 当 Python 项目管理的地方：项目名就是仓库名 `qtcloud-course`，`version` 即 `tests` scope 版本，`pytest` 配置写在 `[tool.pytest.ini_options]`（`testpaths = ["tests"]`、`python_files = ["test_*.py"]`）。因此验收套件用 Python 写、用 pytest 跑，在仓库根一条命令跑全量，不另建虚拟环境脚手架或第二套测试框架。

## 3. 用例与业务口径对齐

用例名与断言按业务动作与真实返回写（健康检查、读写鉴权、四资源 CRUD、已移除路由 404、CLI 读写闭环、Studio 渲染后台数据），不写成端点清单或自造阶段名。断言以真实返回值与真实落盘为准；界面关键字与 `docs/api-references/studio/` 规格书对齐，改界面时同步改这里的断言，否则端到端测试会先红。

## 4. 数据、环境与失败信息

只用合成夹具：不接生产库、真实身份云用户、真实姓名或线上链接。每个用例自备前置、拿到一套全新的环境（随机端口 `_free_port()`、`tmp_path_factory` 临时目录），不依赖执行顺序；服务子进程用 `_start_server` / `_stop_server` 管理、输出用 `DEVNULL` 重定向、fixture 在 `finally` 块中终止进程，不用 `setup_class` / `teardown_class` 操作磁盘文件。失败信息要能指出断在哪一段、哪个端点或哪条命令（每个 HTTP 请求后必须断言状态码）。缺 `ffmpeg` / `ffprobe`、Xvfb、tesseract 等外部工具时明确跳过并写明原因，不影响其他用例。

## 5. 跑法与闸门

跑法：仓库根 `uv run pytest -v`（单独跑某个文件用 `uv run pytest tests/test_provider.py -v`）。改动套件或改到业务口径后，本地全绿才提交；测试不写进各端自己的测试目录。视频可播放性测试需要 `ffmpeg` 与 `ffprobe`，缺失时自动跳过。

## 6. 版本与发布

`tests` 是独立 scope，走 `tests/*` tag 线：版本号在根 [pyproject.toml](../pyproject.toml)，变更先记入 [CHANGELOG.md](CHANGELOG.md) 的 `Unreleased`，发布时切成版本条目（如 `[0.1.0] - 日期`），并按仓根 [CONTRIBUTING.md](../CONTRIBUTING.md) 的发布流程打 tag 建 Release：

```bash
qtcloud-devops release publish --version tests/<version> --yes
```

tests 无部署流水线，tag + Release 即发布；发布后回填 tag、`uv run pytest -v` 结果与根 [STATUS.md](../STATUS.md) 的 Tests 行。版本号、正式 tag 与父仓 / 根仓指针推送需用户发令，已发 tag 不移动、不重打。

## 7. 链接与历史

指向仓根文件（STATUS、CONTRIBUTING 等）的链接用 GitHub 绝对地址。已发布的 CHANGELOG 条目与历史证据不重写；需要更正时写新的更正条目或当轮报告里留痕。
