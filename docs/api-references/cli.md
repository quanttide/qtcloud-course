# 命令行参考

`qtcloud-course` 是量潮课程云的命令行工具（包名 `qtcloud-course-cli`），按资源分四组命令：`course`（课程）、`lesson`（课时）、`scene`（场景）、`criterion`（验收标准）。每组都有 `list` / `get` / `create` / `update` / `delete`；`course` 与 `lesson` 另有配套方案组装的三级命令（蓝图 / 例子 / 计划 / 提示词预览与课时需求 / 意图 / 蓝图字段）。

## 安装

从源码安装：

```bash
cargo install --path src/cli
```

安装后可执行文件名为 `qtcloud-course`。

## 命令总览

```text
qtcloud-course course list                 列出全部课程
qtcloud-course course get <id>             查看单个课程
qtcloud-course course create <file>        用 JSON 文件新建课程
qtcloud-course course update <id> <file>   用 JSON 文件整体更新课程
qtcloud-course course delete <id>          删除课程

qtcloud-course lesson list <course>        列出某课程的课时
qtcloud-course lesson get <id>             查看单个课时
qtcloud-course lesson create <course> <file>   在某课程下新建课时
qtcloud-course lesson update <id> <file>   用 JSON 文件整体更新课时
qtcloud-course lesson delete <id>          删除课时

qtcloud-course scene list <lesson>         列出某课时的场景
qtcloud-course scene get <id>              查看单个场景
qtcloud-course scene create <lesson> <file>    在某课时下新建场景
qtcloud-course scene update <id> <file>    用 JSON 文件整体更新场景
qtcloud-course scene delete <id>           删除场景

qtcloud-course criterion list <lesson>     列出某课时的验收标准
qtcloud-course criterion get <id>          查看单个验收标准
qtcloud-course criterion create <lesson> <file>   在某课时下新建验收标准
qtcloud-course criterion update <id> <file>   用 JSON 文件整体更新验收标准
qtcloud-course criterion delete <id>       删除验收标准

# 课程三级命令（方案组装）
qtcloud-course course blueprint get <course>                 查看课程蓝图
qtcloud-course course blueprint update <course> <file>       写入课程蓝图（不存在则创建）
qtcloud-course course example list <course>                  列出某课程的例子版本
qtcloud-course course example get <course> <version>         查看单个例子版本
qtcloud-course course example update <course> <version> <file>   写入例子版本（不存在则创建）
qtcloud-course course plan list <course> [--example <v>] [--scope <s>]   列出计划（可过滤）
qtcloud-course course plan create <course> <example> <scope> 生成计划（大模型组装）
qtcloud-course course prompt get <course> <example> <lesson> 查看组装提示词预览

# 课时三级命令（教学层字段）
qtcloud-course lesson requirement get <lesson>               查看课时需求
qtcloud-course lesson requirement update <lesson> <file>     更新课时需求
qtcloud-course lesson intent get <lesson>                    查看课时意图
qtcloud-course lesson intent update <lesson> <file>          更新课时意图
qtcloud-course lesson blueprint get <lesson>                 查看课时蓝图
qtcloud-course lesson blueprint update <lesson> <file>       更新课时蓝图
```

## 环境变量

| 变量 | 说明 | 默认值 |
|------|------|--------|
| `QTCLOUD_API_BASE_URL` | 课程服务基址（读写命令使用） | `http://localhost:8080` |
| `QTCLOUD_COURSE_AUTH_URL` / `--auth` | 令牌所属的身份云地址，须与登录时一致 | `https://api.quanttide.com/qtcloud-auth` |
| `QTCLOUD_CREDENTIALS` | 共享凭据文件路径 | `~/.config/quanttide/credentials.json` |

生产环境把 `QTCLOUD_API_BASE_URL` 指向 provider 的服务基址（如 `https://api.quanttide.com/qtcloud-course`）；本地开发指向 `http://localhost:8080`。

## 读写课程服务

读写命令与 [Provider API 参考](provider/index.md) 的路由一一对应。资源名固定为单数：`course`、`lesson`、`scene`、`criterion`，不接受复数写法。

| 命令 | 请求 |
|------|------|
| `course list` | `GET /courses` |
| `lesson list <course>` | `GET /courses/{id}/lessons` |
| `scene list <lesson>` | `GET /lessons/{id}/scenes` |
| `criterion list <lesson>` | `GET /lessons/{id}/criteria` |
| `course create <file>` | `POST /courses` |
| `lesson create <course> <file>` | `POST /courses/{id}/lessons` |
| `scene create <lesson> <file>` | `POST /lessons/{id}/scenes` |
| `criterion create <lesson> <file>` | `POST /lessons/{id}/criteria` |
| `<resource> get <id>` | `GET /{resource}/{id}` |
| `<resource> update <id> <file>` | `PUT /{resource}/{id}` |
| `<resource> delete <id>` | `DELETE /{resource}/{id}` |

### 读清单

```bash
qtcloud-course course list
qtcloud-course lesson list vibe-creating
qtcloud-course scene list vibe-creating-lesson1-hello-world
qtcloud-course criterion list vibe-creating-lesson1-hello-world
```

分别请求 `GET /courses`、`GET /courses/{id}/lessons`、`GET /lessons/{id}/scenes`、`GET /lessons/{id}/criteria`，输出格式化 JSON。读接口公开，不需要登录。

### 读单条

```bash
qtcloud-course lesson get vibe-creating-lesson1-hello-world
```

按资源名与 ID 请求 `GET /{resource}/{id}`。查不到返回非零退出码并在 stderr 报错。

### 新建

文件是一条实体的 JSON，不带 `id`（由服务端生成）；父级归属由命令参数回填。

```bash
qtcloud-course course create course.json
qtcloud-course lesson create vibe-creating lesson.json
qtcloud-course scene create vibe-creating-lesson1-hello-world scene.json
qtcloud-course criterion create vibe-creating-lesson1-hello-world criterion.json
```

命令打印服务端创建的实体。

### 整体更新

```bash
qtcloud-course lesson get vibe-creating-lesson1-hello-world > lesson.json
# 编辑 lesson.json 后
qtcloud-course lesson update vibe-creating-lesson1-hello-world lesson.json
```

`update` 是整条 PUT 替换，不是打补丁：文件就是替换后的完整实体。命令打印服务端保存后的实体，更新是否生效以返回值为准。

### 删除

```bash
qtcloud-course course delete some-id
```

请求 `DELETE /{resource}/{id}`，成功后输出 `已删除 <resource> <id>`。

> 写入鉴权：读接口公开；`create` / `update` / `delete` 是写操作，须带管理员令牌。令牌从身份云的共享凭据文件按地址取（`~/.config/quanttide/credentials.json`，`QTCLOUD_CREDENTIALS` 可改路径），地址为 `--auth` / `QTCLOUD_COURSE_AUTH_URL`（须与登录时一致）。取不到令牌时命令直接报错退出，不发注定 401 的请求；登录走 `qtcloud-auth login`。

## 三级命令（方案组装与课时教学层字段）

与 [Provider API 参考](provider/courses.md) 的最新实现一一对应。`course` 的三级命令直接打课程子资源；`lesson` 的三个字段命令没有单独端点，会先取整条课时、替换目标字段后整体 PUT。

| 命令 | 请求 |
|------|------|
| `course blueprint get <course>` | `GET /courses/{id}/blueprint` |
| `course blueprint update <course> <file>` | `PUT /courses/{id}/blueprint` |
| `course example list <course>` | `GET /courses/{id}/examples` |
| `course example get <course> <version>` | `GET /courses/{id}/examples/{version}` |
| `course example update <course> <version> <file>` | `PUT /courses/{id}/examples/{version}` |
| `course plan list <course> [--example] [--scope]` | `GET /courses/{id}/plans?example=&scope=` |
| `course plan create <course> <example> <scope>` | `POST /courses/{id}/plans`（请求体 `{"example","scope"}`） |
| `course prompt get <course> <example> <lesson>` | `GET /courses/{id}/prompt/{example}/{lessonId}` |
| `lesson requirement get <lesson>` | `GET /lessons/{id}` 取 `requirement` 字段 |
| `lesson requirement update <lesson> <file>` | 先 `GET /lessons/{id}`，替换 `requirement` 后 `PUT /lessons/{id}` |
| `lesson intent get <lesson>` | `GET /lessons/{id}` 取 `intent` 字段 |
| `lesson intent update <lesson> <file>` | 先 `GET /lessons/{id}`，替换 `intent` 后 `PUT /lessons/{id}` |
| `lesson blueprint get <lesson>` | `GET /lessons/{id}` 取 `blueprint` 字段 |
| `lesson blueprint update <lesson> <file>` | 先 `GET /lessons/{id}`，替换 `blueprint` 后 `PUT /lessons/{id}` |

字段命令收到的 JSON 文件是字段值本身：`requirement` / `intent` 是卡片 `{"title?,content"}`，`blueprint` 是 `{"scenes","criteria","constraints?"}`；文件内容为 `null` 时移除该字段。字段缺失时 `get` 输出 `null`，`update` 打印服务端保存后的完整课时。`course plan create`（写）需管理员令牌，`course plan list` / `prompt get` 与读写前的取数都是公开读。

### 与环境变量配合

```bash
QTCLOUD_API_BASE_URL=http://localhost:8080 qtcloud-course course list
```
