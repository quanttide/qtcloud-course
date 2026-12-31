# 量潮课程云站点（site）

宣传站。React + TypeScript + Vite。

定位：**一句话、一张结构图、一个入口**。全页 51 字，不列具体课程（那是学员站 [lite](../lite) 的活），不摆平台组件与版本（那是开发侧信息）。

## 开发

```bash
npm install
npm run dev      # 本地起服务
npm run test     # 组件测试（vitest + testing-library）
npm run build    # 产物在 dist/，CI 上传到 OSS
```

## 页面结构

两节，没有页脚：

1. 首屏——h1 + 一句话 + 唯一主行动"进去看课"
2. 一门课——结构示意（课程 ▸ 课时 ▸ 场景 + 验收标准），四个词，其余靠嵌套与色块

页面不取课程服务的任何数据，没有生成脚本。

## 文档与规划

- 仓库入口：[README](../../README.md) · AI 特殊文件规则 [AGENTS.md](../../AGENTS.md) · 现状 [STATUS.md](../../STATUS.md) · 固定规则 [CONTRIBUTING.md](../../CONTRIBUTING.md)
- 本端变更历史：[CHANGELOG.md](CHANGELOG.md)
- 规划正本为根 [ROADMAP.md](../../ROADMAP.md)；本目录不设 `ROADMAP.md` / `TODO.md`

## 发布

推送 `site/*` tag 触发 [deploy-site.yml](../../.github/workflows/deploy-site.yml)：lint + test → 构建 → 上传 OSS 桶 `qtcloud-course-site` → 刷新 CDN `course.cloud.quanttide.com`。

tag 形如 `site/vX.Y.Z`，以 `site/*` tag 为版本事实源：发版时同步 `package.json`（含 `package-lock.json`）与 `CHANGELOG.md`，再在对应提交上打同名 tag；CI 会校验 tag 与 `package.json` 版本一致。
