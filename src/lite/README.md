# qtcloud-course-lite

量潮课程云的**课程清单 + 完整入口**——全部课程与课时都在站内点得进去，不跳外部：

- **清单页**（`/`）：四段分级、上线状态，每张卡进课程页
- **课程页**（`/courses/<slug>`）：课程介绍 + 全部课时列表
- **课时页**（`/lessons/<课程>/<课时>`）：内嵌课件正文（课件本身在 `/courses/<目录>/lessons/<课时>.html`），研发中的课也能点开看

链接不带 `#`（路径路由）：OSS 站点托管的 `error_document = index.html` 兼底，深链接直开、刷新、分享都落到 SPA 首页再按路径渲染。

## 分级

| 分级 | 对应 | 课程 |
|---|---|---|
| 通识课程 · 大一 | 先行 | AI创意、AI办公、AI编程 |
| 学科课程 · 大二 | 在建 | （学科基础课，还没有） |
| 领域课程 · 大三 | 在后 | 知识工作、大数据导论、数据工程、课程研发 |
| 职业课程 · 大四 | 接轨社会 | 职业发展（前置，相当于论文写作教学）、生产实习（相当于毕业论文） |

四段是先后关系：先把 AI 当顺手的工具，再打学科基础、进具体领域，最后接轨社会。上线一门，就把一门从「研发中」翻成「已上线」；没上线的课靠课程页与课时页被看见。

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
├── courses.ts     # 课程清单数据（slug、分级、状态、课时 lessons、materialHref / coursePath / lessonPath）
├── App.tsx        # 路径路由三页：清单 → 课程页 → 课时页
└── App.test.tsx   # 顺序、状态计数、课程与课时链接断言
```

## 许可

随仓库 [CC BY 4.0](../../../LICENSE)。
