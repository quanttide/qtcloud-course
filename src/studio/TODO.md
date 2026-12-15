# TODO — Studio

> 定位：qtcloud-course 内容编辑台，覆盖课程云四资源 Course / Lesson / Scene / Criterion。

## 已完成（0.1.0-beta.1）

- [x] 推翻重写：从本地 Markdown 课时工作台改为课程云四资源编辑器
- [x] 课程、课时、场景、验收标准完整 CRUD（经 Provider API）
- [x] 管理员登录（qtcloud-auth `/oauth/token`）与 Bearer token 本地存储
- [x] 场景编辑覆盖全部字段：正文、视频、验证方式、排序、步骤、分支、救援方案、验收标准引用
- [x] 删除二次确认
- [x] `flutter analyze` 零告警、`flutter test` 全部通过、`flutter build web` 通过

## 下一刀

- [ ] 场景列表拖拽排序（目前用 `sortOrder` 字段手动调整）
- [ ] 场景分支目标从已有场景下拉选择（目前手填场景 ID）
- [ ] 编辑验收标准时支持改归属场景
- [ ] 本地 profile 导入 / 导出（把 profile 课时目录映射成课程云结构）
- [ ] ETag / If-Match 并发冲突提示与自动刷新
