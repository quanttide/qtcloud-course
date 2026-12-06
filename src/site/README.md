# 量潮课程云站点（site）

官网。基于 React + TypeScript + Vite 构建，脚手架与 qtcloud-product 的 site 一致。

定位：这是什么、做到哪了、版本往哪发——给出唯一主行动（进学员站看课）。学员站是 [lite](../lite)。

## 开发

```bash
npm install
npm run dev      # 本地起服务，改完即见
npm run test     # 组件测试（vitest + testing-library）
npm run build    # 产物在 dist/，CI 上传到 OSS
```

## 数据从哪来

| 数据 | 来源 | 谁维护 |
|------|------|--------|
| 各端版本与阶段 | `scripts/gen-versions.mjs` 读仓内 package.json / Cargo.toml / pubspec.yaml / CHANGELOG，写到 `src/data/versions.json` | 脚本自动，site 与 lite 共用同一份 |
| 内容规模数字 | `src/data/content.json` | 手写，取自课程服务当前返回；改完课件同步一次 |

版本不要手抄进组件——两个站各抄一份必然漂移，这正是这层脚本存在的原因。

## 页面结构

四屏，每屏一个判断：

1. 现在有什么——能核对的量
2. 内容怎么走——内容 → 服务 → 端 → 交付
3. 各端做到哪了——五个组件各自的阶段
4. 版本从哪出去——发布顺序，未定的画虚线

## 发布

推送 `site/*` tag 触发 [deploy-site.yml](../../.github/workflows/deploy-site.yml)：构建 → 上传 OSS 桶 `qtcloud-course-admin` → 刷新 CDN `course.cloud.quanttide.com`。
