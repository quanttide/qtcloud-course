# Contributing

## 文档分工与特殊文件

特殊文件只写自己那一类内容，同一件事只写一处，其他文件只链接：

- [AGENTS.md](AGENTS.md) — AI 维护特殊文件的规则（职责表与写作更新规则）
- [STATUS.md](STATUS.md) — 各 scope 当前版本、tag、发布与线上回读的唯一现状出处
- [docs/CONTRIBUTING.md](docs/CONTRIBUTING.md) — 文档维护规则：三个分区读者边界、事实单点、文档站发布闸门
- [tests/CONTRIBUTING.md](tests/CONTRIBUTING.md) — 验收维护规则：只验跨端、跑法与合成夹具、tests 发布闸门
- 本文件 — 长期适用的测试分层、发布流程与版本线规则；各 scope 的 `CHANGELOG.md` 记已发布变更；`README.md` 只做导航

## 规划正本在 provider plan

本仓不设本地 `ROADMAP.md` / `TODO.md`（含各 scope 下的同名文件）。规划正本在 provider plan，已迁移的 scope 为 root / lite / cli / studio / provider / site（见根 [CHANGELOG.md](CHANGELOG.md) 的迁移条目）；本地文档只留指针，不写版本计划与建议版本号。

## 各 scope 版本线

各 scope 版本事实源与 tag 线如下；版本号与正式发布由用户拍板，AI 不改版本字段、不打 tag、不做部署。

| scope | 版本事实源 | tag 线 |
|-------|------------|--------|
| `provider` | `src/provider/version.go` | `provider/v<版本>` |
| `lite` | `src/lite/package.json` | `lite/v<版本>` |
| `site` | `src/site/package.json` | `site/v<版本>` |
| `studio` | `src/studio/pubspec.yaml` | `studio/v<版本>` |
| `cli` | `src/cli/Cargo.toml` | `cli/v<版本>` |
| `docs` | `docs/CHANGELOG.md` 版本条目 | `docs/v<版本>` |
| `tests` | 根 `pyproject.toml` 的 `version` | `tests/v<版本>` |

## 测试

### 测试分层

| 层 | 工具 | 位置 | 职责 |
|---|------|------|------|
| **单元测试** | `go test` | `src/provider/` | 数据模型、存储层、Handler，覆盖率 ≥95% |
| **集成测试** | `pytest` | `tests/` | 服务端启动、API 端到端、数据 fixture 校验、视频可播放性 |

### 运行

```bash
# 单元测试
cd src/provider && go test ./... -count=1 -cover

# 全部集成测试
uv run pytest -v
```

视频可播放性测试需要 `ffmpeg` 和 `ffprobe`。缺失时自动跳过，不影响其他测试。

### 目录约定

```
tests/
├── conftest.py          # 共享 fixture
├── test_fixtures.py     # fixture 数据模型校验
├── test_provider.py     # 服务端 API 端到端
└── fixtures/            # JSON 模拟数据
    ├── programs.json
    ├── courses.json
    ├── phases.json
    ├── lessons.json
    ├── scenes.json
    └── classes.json
```

### 集成测试要求

1. **资源隔离** — 每个测试方法创建自己的数据，不依赖执行顺序。视频测试用 `tmp_path_factory` 创建临时目录
2. **服务端管理** — 通过 `_start_server` / `_stop_server` 管理服务实例。使用 `DEVNULL` 重定向子进程输出。端口用 `_free_port()` 动态分配
3. **断言** — 每个 HTTP 请求后必须断言状态码。404 测试用 `@pytest.mark.parametrize` 批量覆盖
4. **数据 fixture** — 所有 JSON 必须通过 `test_fixtures.py` 的 schema 校验。跨文件引用必须可解析（Scene → Lesson、Phase → Course）
5. **清理** — fixture 在 `finally` 块中终止进程。不使用 `setup_class` / `teardown_class` 操作磁盘文件

### 命名规范

| 类型 | 格式 | 示例 |
|------|------|------|
| Go 测试文件 | `*_test.go` | `store_test.go` |
| Python 测试文件 | `test_*.py` | `test_provider.py` |
| 测试类 | `Test<Name>` | `TestProgramCRUD` |
| 测试方法 | `test_<场景>` | `test_serve_existing_file` |
| fixture JSON | `<资源>s.json` | `phases.json` |

---

## 发布

组件发布使用 `qtcloud-devops`。详情见 [`src/provider/CONTRIBUTING.md`](src/provider/CONTRIBUTING.md)。版本号与正式发布由用户拍板：AI 不自行改版本字段、不打 tag、不做部署，父仓 / 根仓指针推送需用户发令。

### 前置条件

- 已安装 [qtcloud-devops](https://github.com/quanttide/qtcloud-devops)
- 拥有仓库推送权限

### 快速参考

```bash
# 更新版本号 → 提交 → 发布
qtcloud-devops release publish --version <scope>/<version> --yes
```

`scope` 列表（`.quanttide/devops/contract.yaml`）：

| scope | 组件 | 目录 |
|-------|------|------|
| `cli` | CLI 工具 | `src/cli` |
| `provider` | API 服务端 | `src/provider` |
