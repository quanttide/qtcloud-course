# qtcloud-course-studio

量潮课程云 Studio：**课程云四资源编辑台**。通过课程云 Provider API 完整管理课程、课时、场景与验收标准。

## 能力

- **课程 `Course`**：列表、新建、编辑、删除；字段 `title` / `name` / `level` / `description`
- **课时 `Lesson`**：按课程列出、新建、编辑、删除；字段 `title` / `courseId` / `content`
- **场景 `Scene`**：按课时列出、新建、编辑、删除；字段覆盖 `title` / `slug` / `body` / `videoUrl` / `verifyTip` / `sortOrder` / `steps` / `choices` / `fallback` / `criteria`
- **验收标准 `Criterion`**：按课时列出（含场景级）、新建（课时级或挂到场景）、编辑、删除

界面单页三栏式：左侧课程与课时树，右侧课程表单或课时工作区（课时字段 + 场景列表 + 验收标准列表）；删除操作有二次确认。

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
| `lib/services/course_api.dart` | `CourseRepository` 契约与 `CourseApi` 客户端（四资源 CRUD、错误口径、token 注入） |
| `lib/services/auth_api.dart` | qtcloud-auth 登录与 token 本地存储 |
| `lib/screens/studio_screen.dart` | 主界面：侧栏课程/课时树 + 右侧编辑区与 CRUD 编排 |
| `lib/widgets/course_editor.dart` | 课程表单 |
| `lib/widgets/lesson_workspace.dart` | 课时字段 + 场景列表 + 验收标准列表 |
| `lib/widgets/scene_dialog.dart` | 场景新建/编辑对话框（全部字段） |
| `lib/widgets/criterion_dialog.dart` | 验收标准新建/编辑对话框 |
| `lib/widgets/confirm.dart` | 删除二次确认 |

## 许可

随仓库 [CC BY 4.0](../../../LICENSE)。
