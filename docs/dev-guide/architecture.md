# 架构

五个组件各自独立，服务端是唯一数据出口：

```
data/profile（内容正本）
      │  seed
      ▼
src/provider  ──► OSS（每表一个 JSON 对象）
      │  HTTP
      ├──► src/lite      学员看课
      ├──► src/studio    课时工作台
      ├──► src/cli       命令行
      └──► src/site      宣传站（只读，不取课程数据）
```

## studio 内部分层

Models → Services → Screens：

```
lib/
├── models/lesson.dart            课时模型（唯一模型）
├── services/
│   ├── lesson_store.dart         读写入口（web / io 两实现）
│   ├── lesson_md.dart            Markdown 双向转换
│   └── directive.dart            自定义语法的注册表分发
└── screens/workbench_screen.dart 唯一一屏：课时工作台
```

数据流：启动 → `lesson_store` 读课时 Markdown → `lesson_md` 解析为模型 → workbench 渲染预览 → 编辑后经 `lesson_md` 序列化写回。

## provider 分层

```
cmd/server, cmd/seed          入口
internal/handler              HTTP 层（四资源各一套 CRUD）
internal/store                memory / local / OSS 三种实现
internal/domain               实体定义
```

路由常量在 toolkit：`quanttide-course-toolkit/packages/go/pkg/api.go`，provider 与 cli 共用同一份，不各写一遍。
