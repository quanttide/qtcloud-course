# qtcloud-course-studio

量潮课程云 Studio：**专业课程创作工作室**。通过课程云 Provider API 完整管理课程、课时、场景与验收标准。

## 能力

- **课程 `Course`**：课程首页编辑式列表、新建课程、课程详情（标题区 + 课时目录）、编辑课程信息、删除；字段 `title` / `name` / `level` / `description`
- **课时 `Lesson`**：按课程列出、新建、三段式课时工作区（课时信息 / 学习场景 / 验收标准）、编辑、删除；字段 `title` / `courseId` / `content`
- **场景 `Scene`**：按课时列出、右区场景编辑器（五组字段 + 底部固定操作栏 + 未保存修改拦截）、删除；字段覆盖 `title` / `slug` / `body` / `videoUrl` / `verifyTip` / `sortOrder` / `steps` / `choices` / `fallback` / `criteria`
- **验收标准 `Criterion`**：按课时列出（含场景级）、新建（课时级或挂到场景）、编辑、移动归属（只改 `sceneId`）、删除

界面采用「编辑工作室 + 专业创作工作台」视觉语言：课程首页为三层信息组织（顶栏 / 工作区标题区 / 编辑式课程列表区），进入课程后为左侧 280px 课程与课时导航 + 右侧内容工作区（窄窗 < 1024px 折叠为抽屉）；删除操作有分对象级联影响二次确认。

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
| `lib/services/course_api.dart` | `CourseRepository` 契约与 `CourseApi` 客户端（四资源 CRUD、全局课时列表、错误口径、token 注入） |
| `lib/services/auth_api.dart` | qtcloud-auth 登录与 token 本地存储 |
| `lib/screens/studio_screen.dart` | 主界面：课程首页与课程内工作区编排、窄窗抽屉、未保存拦截与 CRUD 调度 |
| `lib/screens/login_screen.dart` | 管理员登录页（暖纸白底色 + 纯白居中卡片） |
| `lib/widgets/course_home.dart` | 课程首页（工作区标题区 + 轻量搜索 + 编辑式课程列表） |
| `lib/widgets/course_detail.dart` | 课程详情（标题区 + 基本信息 + 课时目录） |
| `lib/widgets/course_editor.dart` | 新建课程 / 编辑课程信息表单 |
| `lib/widgets/lesson_workspace.dart` | 三段式课时工作区（课时信息 / 学习场景 / 验收标准） |
| `lib/widgets/scene_editor.dart` | 场景编辑器（五组字段 + 底部固定操作栏 + 脏状态跟踪） |
| `lib/widgets/criterion_dialog.dart` | 验收标准新建/编辑与移动归属对话框 |
| `lib/widgets/confirm.dart` | 删除二次确认（分对象写明级联影响） |

## 许可

随仓库 [CC BY 4.0](../../../LICENSE)。
