# qtcloud-course-studio

量潮课程云 Studio：课程编辑工具。通过课程云 Provider API 完整管理课程、课时、场景与验收标准。

## 能力

- **课程 `Course`**：课程首页编辑式列表、新建课程、课程详情（标题区 + 课时目录）、编辑课程信息、删除；字段 `title` / `name` / `level`（学年字典 key）/ `description`；学年下拉与展示文案来自 `GET /levels`（`label ?? key`）
- **课时 `Lesson`**：按课程列出、新建、三段式课时工作区（课时信息 / 场景 / 验收标准）、编辑、删除；字段 `title` / `courseId` / `content`
- **场景 `Scene`**：按课时列出、右区场景编辑器（五组字段 + 底部固定操作栏 + 未保存修改拦截）、删除；字段覆盖 `title` / `slug` / `body` / `videoUrl` / `verifyTip` / `sortOrder` / `steps` / `choices` / `fallback` / `criteria`
- **验收标准 `Criterion`**：按课时列出（含场景级）、新建（课时级或挂到场景）、编辑、移动归属（只改 `sceneId`）、删除
- **教学层与计划组装（Provider v0.2.3）**：课程需求 / 课程意图卡片、课时需求 / 课时意图、课时蓝图（场景骨架 / 验收文案 / 约束）随实体读写；课程详情提供课程蓝图（按章编排课时）、例子版本（名物填空）、计划组装（按例子版本与范围生成）；课时工作区可按例子版本预览提示词

界面采用三层信息组织：课程首页为顶栏 / 标题区 / 课程列表区，进入课程后为左侧 280px 课程与课时导航 + 右侧内容区（窄窗 < 1024px 折叠为抽屉）；课时工作区默认展示态以场景为主内容、课时信息与教学层为只读辅助区，点击 `编辑课时信息` 进入统一编辑态；场景默认进入场景展示页，点击 `编辑场景` 进入五分区场景编辑器（单场景单保存事务）；删除操作有分对象级联影响二次确认。

## 登录与接口

读写走课程云 Provider：GET 公开，POST / PUT / DELETE 需要 qtcloud-auth 管理员 token（`role=admin`）。顶栏「管理员登录」调用 qtcloud-auth `/oauth/token`，token 存在本地 `shared_preferences`，写请求自动带 `Authorization: Bearer ...`。

接口基址默认：

- release：`https://api.quanttide.com/qtcloud-course`
- debug：`http://localhost:8080`

可在构建时覆盖：

```bash
flutter run \
  --dart-define=QTCLOUD_COURSE_API_BASE_URL=http://localhost:8080 \
  --dart-define=QTCLOUD_AUTH_API_BASE_URL=http://localhost:8080
```

浏览器写接口依赖 Provider 放行 CORS `Authorization` 头（provider `v0.2.1`）。

## 运行 / 测试

```bash
flutter pub get
flutter run           # 本地运行
flutter analyze       # 零告警
flutter test          # 全部通过
flutter build web     # 构建 Web 版
```

## 结构

| 文件 | 职责 |
|------|------|
| `lib/theme/studio_theme.dart` | 8 色设计令牌、全局主题、顶栏与通用编辑式组件 |
| `lib/models/studio_models.dart` | Studio 本地模型：课程 / 课时教学层字段、课程蓝图、例子版本、提示词预览与计划 |
| `lib/services/course_api.dart` | `CourseRepository` 契约与 `CourseApi` 客户端（学年字典 `/levels` 读取、四资源 CRUD、全局课时列表、教学层与计划组装接口、错误口径、token 注入） |
| `lib/services/auth_api.dart` | qtcloud-auth 登录与 token 本地存储 |
| `lib/screens/studio_screen.dart` | 主界面：课程首页与课程内工作区编排（含场景展示页 / 编辑器状态机）、窄窗抽屉、未保存拦截与 CRUD 调度 |
| `lib/screens/login_screen.dart` | 管理员登录页（暖纸白底色 + 纯白居中卡片） |
| `lib/widgets/course_home.dart` | 课程首页（工作区标题区 + 轻量搜索 + 编辑式课程列表） |
| `lib/widgets/course_detail.dart` | 课程详情（标题区 + 基本信息 + 课时目录） |
| `lib/widgets/course_editor.dart` | 新建课程 / 编辑课程信息表单（含需求与意图卡片） |
| `lib/widgets/course_scheme_panel.dart` | 课程需求、课程意图、课程蓝图、例子版本与计划组装 |
| `lib/widgets/blueprint_dialog.dart` | 课程蓝图按章编排课时对话框 |
| `lib/widgets/example_dialog.dart` | 例子版本与课时填空对话框 |
| `lib/widgets/prompt_preview_dialog.dart` | 组装提示词只读预览对话框 |
| `lib/widgets/lesson_workspace.dart` | 课时工作区（展示态：场景主内容 + 只读辅助区；编辑态：课时信息 + 教学层统一保存） |
| `lib/widgets/scene_view.dart` | 场景展示页（完整呈现单个场景，提供编辑 / 删除 / 返回入口） |
| `lib/widgets/scene_editor.dart` | 场景编辑器（五个分区标签 + 编辑状态标签 + 底部固定操作栏 + 脏状态跟踪） |
| `lib/widgets/criterion_dialog.dart` | 验收标准新建/编辑与移动归属对话框 |
| `lib/widgets/confirm.dart` | 删除二次确认（分对象写明级联影响） |

## 文档与规划

- 仓库入口：[README](../../README.md) · AI 特殊文件规则 [AGENTS.md](../../AGENTS.md) · 现状 [STATUS.md](../../STATUS.md) · 固定规则 [CONTRIBUTING.md](../../CONTRIBUTING.md)
- 本端变更历史：[CHANGELOG.md](CHANGELOG.md)
- 规划正本为根 [ROADMAP.md](../../ROADMAP.md)；本目录不设 `ROADMAP.md` / `TODO.md`

## 许可

随仓库 [CC BY 4.0](../../../LICENSE)。
