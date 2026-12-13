# qtcloud-course-lite

量潮课程云的**课程清单 + 完整入口**——全部课程与课时都在站内点得进去，不跳外部：

- **清单页**（`/`）：四段分级、上线状态，每张卡进课程页
- **课程页**（`/courses/<name>`）：课程介绍 + 全部课时列表
- **课时页**（`/lessons/<课程>/<课时>`）：内嵌课件正文（课件本身在 `/courses/<目录>/lessons/<课时>.html`），研发中的课也能点开看

链接不带 `#`（路径路由）：OSS 站点托管的 `error_document = index.html` 兼底，深链接直开、刷新、分享都落到 SPA 首页再按路径渲染。

## 分级

四段课程轴，先后关系：通识（大一）→ 学科（大二）→ 领域（大三）→ 职业（大四）。先把 AI 当顺手的工具，再打学科基础、进具体领域，最后接轨社会。上线一门，就把一门从「研发中」翻成「已上线」。

**哪几门课、每门几个课时，仓里不写**：清单是业务数据，站点取 `/catalog.json`（学员站桶根，`Cache-Control: no-cache`），改目录只改 OSS 上那个对象：

```bash
ossutil cp catalog.json oss://qtcloud-course-lite/catalog.json -f
```

本地开发先把对象取到 `public/catalog.json`（已 gitignore），否则清单页会提示「课程清单没取到」。

## 开发

```bash
npm install
npm test        # vitest
npm run lint    # eslint
npm run build   # tsc -b && vite build

../../scripts/sync-material.sh   # 从 profile 仓搬课件进 public/courses（课时页要用就先跑）
```

## 结构

```
src/
├── courses.ts     # 清单加载与落位规则（loadCatalog → /catalog.json；loadCatalog / materialHref / coursePath / lessonPath）
├── App.tsx        # 路径路由三页：清单 → 课程页 → 课时页
└── App.test.tsx   # 顺序、状态计数、课程与课时链接断言
```

## 许可

随仓库 [CC BY 4.0](../../../LICENSE)。
