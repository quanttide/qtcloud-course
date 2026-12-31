# qtcloud-course-lite

量潮课程云的**课程清单 + 完整入口**——全部课程与课时都在站内点得进去，不跳外部：

- **清单页**（`/`）：按学年分级，每张卡进课程页
- **课程页**（`/courses/<name>`）：课程介绍 + 全部课时列表
- **课时页**（`/lessons/<课程>/<课时 ID>`）：按课程服务的结构化课时内容渲染（课时、场景与验收标准），一次一步推进；底部提供上一课 / 下一课入口

链接不带 `#`（路径路由）：OSS 站点托管的 `error_document = index.html` 兼底（`HttpStatus = 200`），深链接直开、刷新、分享都落到 SPA 首页再按路径渲染。

## 学年分级

课程层级只有学年一个字段：`Course.level` 存学年字典 key，学年字典由课程云后台维护（`GET /levels`，初始 `大一 → 大二 → 大三 → 大四 → 研一 → 研二`）。站点按字典 `sortOrder` 升序分组，标题取 `label ?? key`，空学年不显示，字典里查不到的学年归到末尾（不丢课程）。上线一门，就把一门从"研发中"翻成"已上线"。

**哪几门课、每门几个课时，仓里不写**：清单事实源在课程服务（provider），站点取 `GET /courses` 与各课程 `GET /courses/{id}/lessons` 组装成 `{courses, lessons}`。课时正文、场景与验收标准同样来自课程服务（`GET /lessons/{id}`、`/lessons/{id}/scenes`、`/lessons/{id}/criteria`）。Studio 通过 provider 修改课程/课时后，Lite 刷新即可见。

课时路由一律使用课程服务的课时 ID：`/lessons/<课程>/<课时 ID>`。没有结构化课时的条目只显示占位，不生成入口。

课程服务基址：release 默认 `https://api.quanttide.com/qtcloud-course`，本地 dev 默认 `http://localhost:8080`；需要覆盖时设 `QTCLOUD_COURSE_API_BASE`（环境变量文件不入仓）。

## 开发

```bash
npm install
npm test        # vitest
npm run lint    # eslint
npm run build   # tsc -b && vite build
```

## 结构

```
src/
├── api.ts         # 课程服务客户端（课程清单 / 学年字典 / 课时 / 场景 / 验收）
├── courses.ts     # 清单加载、学年分组与落位规则（loadCourses → provider；groupByLevel / coursePath / lessonPath）
├── App.tsx        # 路径路由三页：清单 → 课程页 → 课时页
└── App.test.tsx   # 顺序、状态计数、课程与课时链接断言
```

## 文档与规划

- 仓库入口：[README](../../README.md) · AI 特殊文件规则 [AGENTS.md](../../AGENTS.md) · 现状 [STATUS.md](../../STATUS.md) · 固定规则 [CONTRIBUTING.md](../../CONTRIBUTING.md)
- 本端变更历史：[CHANGELOG.md](CHANGELOG.md)
- 规划正本为根 [ROADMAP.md](../../ROADMAP.md)；本目录不设 `ROADMAP.md` / `TODO.md`

## 许可

随仓库 [CC BY 4.0](../../../LICENSE)。
