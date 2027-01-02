# CHANGELOG

## [Unreleased]

## [0.2.2-alpha.1] - 2027-01-02

### Changed

- 预发布环境 staging（`quanttidetech.com`）与 Release 触发：部署改 GitHub Release published 触发并按 prerelease 分流，staging 用桶 `qtcloud-course-staging-lite`、域名 `lite.course.cloud.quanttidetech.com`、状态 `qtcloud-course/staging.tfstate`；构建注入 `QTCLOUD_COURSE_API_BASE`

## [0.2.1] - 2027-01-02

### Fixed

- **Safari 16.4 之前白屏**：产物里带正则 lookbehind（`(?<!`），Safari 16.4 之前解析即抛 SyntaxError、整包不执行。来源是 react-quanttide-course → remark-gfm 的 GFM 自动链接扩展 `mdast-util-gfm-autolink-literal`（裸 URL / `mailto:` / `xmpp:` 三条自动链接规则）与 `micromark-extension-gfm-autolink-literal`；构建期用 `resolve.alias` 把这两个包换成本地空扩展替身（`src/shims/`），裸 URL 不再自动变链接，其它 GFM 能力不动
- 构建守卫 `forbidLookbehindRegex`：产物扫到 `(?<=` / `(?<!` 即 build 失败并点名片段；`build.target` 压到 `es2017`

## [0.2.0] - 2026-12-23

### Added

- `GET /levels` 学年字典加载（`fetchLevels`）；单测覆盖字典乱序返回按 `sortOrder` 排序、未知学年归尾、空学年归未指定学年、`label ?? key`

### Changed

- **学年模型**：课程层级由段位改为学年（`Course.level` 存学年字典 key）；课程清单按学年字典 `sortOrder` 升序分组，标题取 `label ?? key`，空学年不显示，字典里查不到的学年归到末尾（不丢课程）
- 课程页与课程卡的学年展示改用字典文案（`levelLabel`）；页首说明改为学年口径
- 解耦 `quanttide-course@0.1.0` 的 `Level` / `LEVELS` / `groupByLevel` 硬编码：Lite 本地维护 `Course` / `Lesson` / `Level` / `CourseList` 模型与分组规则，课程清单与学年字典直接按 provider 契约读取；课时内容客户端仍复用标准库

## [0.1.3] - 2026-12-16

### Changed

- **全面淘汰成品课件与静态 HTML iframe**：全部课时改为按课程服务的结构化内容（课时 / 场景 / 验收标准）统一渲染；课时路由一律按课时 ID 落位，不再读取课件路径
- 课时页底部增加「上一课 / 下一课」导航，按课程内课时顺序切换

### Removed

- 删掉成品课件分支与 `contentHref` / `lessonSlug` 落位；删除静态课件同步脚本 `scripts/sync-material.sh`，部署流程不再搬运或重传课件 HTML

### Fixed

- 深链（`/courses/:name`、`/lessons/:课程/:课时`）直接打开返回 HTTP 200：OSS 站点托管 `ErrorDocument.HttpStatus` 设为 200，部署流程每次应用
- 只有课程服务结构化正文（`content` 为空）的课时改用课时 ID 落位，修复 `production-internship` 等课程的课时链接全指向 `/lessons/<课程>/`（落到首页）；缺课时段的旧链接回到所属课程页

## [0.1.2] - 2026-12-15

### Changed

- 课程清单与课时目录改从课程服务取（`GET /courses` + `GET /courses/{id}/lessons`），不再读学员站桶的静态 `/courses.json`；Studio 改完 provider 刷新即见
- 课程服务基址改为代码默认（release `https://api.quanttide.com/qtcloud-course`，dev `http://localhost:8080`），仍可用 `QTCLOUD_COURSE_API_BASE` 覆盖；移除入仓的 `.env.production`
- 构建期环境变量 `VITE_API_BASE` 更名为 `QTCLOUD_COURSE_API_BASE`

### Removed

- 删除版本数据 `src/data/versions.json`、页脚版本链接与 `scripts/gen-versions.mjs` 生成链（lite / site 的 `gen:data` 前置脚本一并移除）

## [0.1.1] - 2026-12-15

### Changed

- 课程清单模型、清单加载与课程服务客户端改用 `quanttide-course@0.1.0` 标准库，站点只留路由与落位规则；课时内容类型随标准库更名为 `LessonContent`
- 课时内容展示改用 `react-quanttide-course@0.1.0` 的 `LessonContentView`（正文由 `react-markdown` 渲染），删除本地重复实现

## [0.1.0] - 2026-12-13

### Changed

- **清单改成两张表，课时按 `courseId` 挂到课上**：`courses.json` 现在是 `courses` 与 `lessons` 两串，课时不再嵌在课程里；站点用 `lessonsOf(list, course)` 按外键取。课程字段 `id`（UUID）/ `title` / `name` / `level` / `description`，课时字段 `title` / `id`（结构化正文才有）/ `courseId` / `content`，与 toolkit 的 Course、Lesson 一致。

- **课程加 `id`（UUID），课时字段改名**：`Course.id` 是 UUID，跨系统认课用，与路由短名 `name` 分开；课时的 `lessonId` 改名 `id`，`material` 改名 `content`（`materialHref` 随之改 `contentHref`）。OSS 上清单已重写。

- **清单压成一层**：删掉 `tracks` 容器与 `note`，课程平铺在 `courses` 里，每门课用一个 `level` 写明属于哪一段，取值就取正式定义那一组（通识 / 学科 / 领域 / 职业）；`stage`（大一…大四）与那段一对一，删掉；原来的"入门 / 进阶 / 高阶 / 实训"不再单列。
- **清单只留读者用得上的字段**：删掉 `audience`（页面不渲染、信息与介绍重叠）、`online`（已不在页面出现、无人读）、`modules`（与介绍讲同一串步骤，且全是课内做法名）；课程从"各写一遍段名"改成段里挂课，`Course` 不再有 `track`，四段的定义只留在 `tracks[]` 一处。

- **清单文件名 `catalog.json` 改名 `courses.json`**：catalog 是个空说法，说的是哪门东西的目录没有交代；这份东西就是课程清单。类型 `Catalog` 随之改 `CourseList`，加载函数 `loadCatalog` 改 `loadCourses`。OSS 上两个键已换，旧键删掉。
- **清单字段改名，与课程服务对齐**：课程名 `name` → `title`，路由短名 `slug` → `name`，课程介绍 `summary` → `description`。`catalog.json` 同步改好并已传上 OSS，站点与数据同时到位，不兼容旧字段。

- **删掉学员站那套页面文字**：页脚"学员站 v…"、每门课的受众描述、"已上线／研发中"状态标签、入口上的课时数，都不属研发入口该说的话。课程卡入口从"查看课程（N 课时）→"改成"查看课程 →"。
- **标题与描述改成说清这个站是什么**（含路由切换时设的 `document.title`）：`<title>` 是"量潮课程云Lite"，`description` 写研发入口——列出待验证的课程，点进去逐场景试做、对验收标准打勾，判断能不能发布。原来写的是"课程清单与课程、课时入口，点进去直接看课件正文"，说的是学员挑课。

## [0.1.0-rc.5] - 2026-12-09

### Changed

- **课程清单改从 OSS 取，代码里不再硬编码业务数据**：`src/courses.ts` 里 10 门课与四段分级整份搬到学员站桶根 `/catalog.json`（`Cache-Control: no-cache`），启动时 `loadCatalog()` 拉取，取不到给提示、不回退代码里的副本；本地开发把对象取到 `public/catalog.json`（gitignore，不入仓）。构建产物里已无课程名

## [0.1.0-rc.4] - 2026-12-09

### Changed

- **AI写作课示例分工改回（对齐课堂 `provider/v0.1.5` 口径）**：课时 1 古代（皇城根下面摊 × 落难女帝，rc.3 误放课时 1 的现代示例撤回，只留一句"改现代是课时 2 的事"）、课时 2 改现代（夜市面摊 × 落难女总裁，补"改到现代就是这三样"与两版一句话、现代版扩写段）、课时 3 改设定（撤回自由组合，回到约束卡换那套规则）

## [0.1.0-rc.3] - 2026-12-09

### Changed

- **AI写作课示例改为现代夜市摆摊 × 落难女总裁**：课时1、2 共用同一示例（同一套骨架换壳后叙事逻辑一致），自由组合两个元素移到课时3（与约束卡同时生效）；课件由 `sync-material.sh` 从 profile 仓拉最新，三件套（md/json/html）同步

## [0.1.0-rc.2] - 2026-12-07

### Added

- **AI创意补齐阶段 2 三课**：清单从 4 条改 6 条，新增"从一个情绪出发 · 发散、指认、展开"（2.2）与"章末外检 · 三个人，三种讲法"（2.3）；两课都先走成品课件 iframe（课程服务未灌）
- 课程摘要与模块同步阶段 2 口径：自己从头讲、从一个情绪发散、章末交一轮外检；模块补"情绪发散""章末外检"


## [0.1.0-rc.1] - 2026-12-07

### Added

- **AI创意加课时2.1"展示而非告知 · 从头讲一个故事"**（`phase2-realworld/lesson1-show-not-tell`）：阶段 2 实战，故事自己从头编——找一件遮字也读得懂的人类作品 → 让 AI 画同一件事并抄下它塞的旁白标签 → 逐条划掉多余的告知 → 自己定人物情境转折排 4 页 10 格 → 逐格只留展示 → 拼成"人类作品/AI作品/划掉/我们的漫画"四格发出去；课件未灌进课程服务，先走成品课件 iframe

## [0.1.0-beta.15] - 2026-12-07

### Added

- **AI创意加课时3"拿出去 · 找三位读者看你的漫画"**：找一位熟人、一位不太熟、一位陌生人看课时1 那四页，只问三问（第一眼以为是什么故事、哪一页哪一格没看懂、会不会转给朋友），记原话不辩论、取三人交集定三处、改一轮重发；课件未灌进课程服务，先走成品课件 iframe

### Changed

- 大数据导论从领域 · 大三移到大二 · 学科：`track` 改 `学科`，清单页归入"学科课程 · 大二"，领域段只剩知识工作、数据工程、课程研发
- 生产实习课程页摘要补作业口径：第一周四个测评做完一个交一份，走飞书在线表单，截止每周日晚 20:00 前（可延后 2–3 天，不扣分），按优秀／良好／合格／不合格四级评分

## [0.1.0-beta.14] - 2026-12-06

### Changed

- **生产实习改按四周 Phase 口径上线**：摘要改为"四周合成一个 Phase，一周一类任务"，模块由"理解业务／识别机会／验证 Demo／提交立项"改为"测评与记录／提案／贡献／外部反馈"，`online` 置为 true
- 课时清空：原"使用量潮第二大脑"一条课件（profile 里缺 html，线上点进去是空的）撤下；四周课时现由课堂 Lite（`lite.class.quanttide.com/courses/production-internship`）承载，本站课件未上站前不列空壳课时，课程页走空态

## [0.1.0-beta.13] - 2026-12-06

### Changed

- **课时页改成一次一个场景**：原来把整课场景竖着排成一长页，现在一次只显示一个，看完点"做完这一步，下一步"，走完最后一个场景进收尾屏看这一课的验收标准
- 顶部加进度：一根分段进度条 + "第 N / M 步"，最后一步转为"收尾"
- "← 上一步"可回退；收尾屏可"从头再看一遍"
- 收尾屏没有课时级验收标准时不再空着，改为"做完最后一个场景就算完成"

## [0.1.0-beta.12] - 2026-12-06

### Changed

- **AI办公整门重做并上架预览**：从"一句话摸清家底"的单课改成五课一门，角色是总裁，只回答挣钱的事——编程课让它好玩，办公课让它挣钱
- 五课时：
  - 第 1 课"扒同类的广告怎么放"——三个同类小游戏各玩一局，广告位置／时机／奖励／可否跳过逐项截图，做成对照卡
  - 第 2 课"广告换什么奖励"——换个壳：自问愿不愿意为它看三十秒、下一局还想不想开，定主奖励与频次上限
  - 第 3 课"反推日活，只用公开信号"——TapTap 的评分、评价条数、下载量、评价时间分布全用上，评价率用同类样本自算，不抄行业平均，给三档并写清每环假设
  - 第 4 课"出改动建议，算三档区间"——约束卡下出建议，算式逐项标出处，最坏那档写在第一屏
  - 第 5 课"讲给真人听"——三分钟讲完，让他问"你这数怎么来的"，按最弱假设重算
- 硬约束写进每一课验收：**第一阶段零内部数据**，查不到的写待核清单并说清问谁；收益只给区间不给单点
- 旧单课 `hello-world.html` 不再作为课程入口，其中"替谁问""当场判它一局"两条判据并入新课

## [0.1.0-beta.11] - 2026-12-06

### Added

- **上架"AI写作"课程（通识类 · 大一）**：课程清单第四门通识课，slug `vibe-writing`，五个课时全部可点开看课件
- 五课时与 AI编程同构、各讲一个不同故事：
  - 第 1 课"缝两个元素，压成一句话"——把底层营生与高位身份缝成开局，压进 25 字，再用雪花写作法扩成一段
  - 第 2 课"换个壳，又是新故事"——骨架不动，换营生、身份落差、那套规则，长出第二个故事
  - 第 3 课"这回，你说了不算"——领约束卡（平台／字数／类型／读者／禁忌）再生一个，AI 只做合规审查不给改写
  - 第 4 课"换个模型，盲评一遍"——模型 A 写、模型 B 零上下文盲评、评论发回 A 照改，两轮无新问题即收敛；只有一家模型时按降级做法跑满三轮并注明
  - 第 5 课"拿出去，给人读"——三位真人读者、三个问题、取交集改一轮，公开发一次
- 课件正文在 profile 仓 `data/profile/vibe-writing/phase1-intro/<课时>/index.html`，含可复制提示词；课时页内嵌渲染，不跳外部

### Changed

- 通识分级说明从"三门已上线"改为"四门已上线"
- 课程清单页脚版本行（承接上一版 Unreleased）：学员站与课程站点各自版本取自 `scripts/gen-versions.mjs`，与课程站点同源

## [0.1.0-beta.10] - 2026-12-05

### Changed

- "整理设计：一屏一件事"补齐到全部课时：AI创意两课（重排分镜一页一件事、收焦点一张图只讲一件事）、职场入门（查岗简报一屏一个判断、名片一眼看出该不该找）、课程研发（课程图一屏只讲一关）都已加，连同上一版的 AI编程五课，站上每一课都有这一步
- 其余课时（飞书协作、GitHub 协作、第二大脑、Zed 环境搭建）的课时数据同样加了场景，走课程服务正文渲染，见课程服务数据

## [0.1.0-beta.9] - 2026-12-05

### Fixed

- 整理设计阶段的学生活动文案与验收条数对齐：正文写"做完对一遍四条"，末尾学生活动仍写"按三条对一遍"

## [0.1.0-beta.8] - 2026-12-05

### Changed

- AI编程课五个课时都新增一步**整理设计：一屏一件事**——课时 1-3 与门店看板在实操（或拆解设计）之后插 5 分钟阶段，课时 4"拿出去"在课外执行的"做册"后加"排册"；五个课时各补一条验收
- 新增这一步针对的是产物界面普遍一屏塞满：按渐进式披露，像拍电影一样把访问路径分成有先后的几幕，一屏只讲一件事、只留一个主按钮，不加新功能只重排。给 AI 的原话固定成模板，学生可直接复制
- AI编程 `summary` 补上"一屏一件事"这层——四遍做完都要收拾一遍界面

## [0.1.0-beta.7] - 2026-12-05

### Added

- 课时正文接入课程服务（provider）：有内容实体的课时改为按实体渲染——标题、每个场景的正文、卡住时的救援方案、场景级与课时级验收标准、判定方式与失败处置，全部来自 API；没有结构化源的成品课件仍整页嵌入（iframe），站上两种形态并存
- `src/api.ts`（provider 客户端，`VITE_API_BASE` 构建期注入）与 `Markdown.tsx`（极简渲染：标题/段落/列表/粗体/行内代码，不引第三方渲染器）
- 生产实习挂上 profile 里已有的课时"使用量潮第二大脑"（此前课程页长期是空态）
- 加载中与取不到两种状态都有提示，不白屏

### Changed

- 课时数据加 `lessonId`：指向课程服务里的课时 ID（`<课程目录>-<课时目录>`），由它决定走实体渲染还是嵌成品课件

## [0.1.0-beta.6] - 2026-12-05

### Added

- AI创意 · 课时1"完整制作你的第一部漫画"新增第 4 步**文字检查与精简**：AI 默认出图是文字配图，出完图强制它再想一轮——遮住画面文字看故事还读不读得通，字幕旁白删掉、对话压成一句；场景重排为 5 步（保存与发布变 Scene 5），验收标准补一条
- 课程数据 AI创意 `summary`/`modules` 同步为五步（补"文字瘦身"）

## [0.1.0-beta.5] - 2026-12-04

### Changed

- 链接去掉 `#`：hash 路由改路径路由（课程页 `/courses/<slug>`、课时页 `/lessons/<课程>/<课时>`），深链接可直开、可分享；课时页走 `/lessons/` 前缀与课件目录 `/courses/<目录>/lessons/` 错开（`vite preview` 的 sirv 会把同形路径自动补 `.html` 猜成课件文件）；`materialHref()` 改绝对路径——路径路由下相对路径会按当前页 URL 解析错
- 兼底依赖 OSS 站点托管的 `error_document = index.html`（`manifests/terraform/lite.tf` 已配），未改 IaC

## [0.1.0-beta.4] - 2026-12-04

### Added

- 站内完整入口（hash 路由三页）：清单页 `#/` → 课程页 `#/courses/<slug>` → 课时页 `#/courses/<slug>/lessons/<课时>`；课时页内嵌课件正文，地址栏可分享、可直开
- 课程数据补全课时：每门课挂 `lessons[]`（标题 + profile 课件路径），AI编程 5 课时（含第二章门店看板）、AI创意 2 课时，共 10 份课件随 `sync-material.sh` 上站——不再只有第一课时
- `slug` 与 `coursePath()` / `lessonPath()` / `lessonSlug()`：路由地址的唯一来源，落位规则仍与 `sync-material.sh` 同一套

### Changed

- 取消引用学员端（qtclass）：删掉 `LITE_URL` 与"去上课 →"外链，课程卡改为"查看课程（N 课时）→"站内入口；课程页对课件还没上站的课给空态

## [0.1.0-beta.3] - 2026-12-02

### Added

- 课时 1（AI编程 · 照着做 Hello World）新增 26 秒竖版引导视频：课件页面顶部多一块播放器，课件 `assets/` 随 `sync-material.sh` 一并上站（竖版 1080×1920，可投屏，也可直接发到学员自己的账号）

### Changed

- AI教学改名**课程研发**，从通识 · 大一移到**领域 · 大三**：内容本就是"把一件你熟的事做成一门课"，与 `course-development` 课件（原 vibe-teaching 改名）对上，卡片挂预览
- 通识注记改"三门都在学员端"；README 分级表同步


## [0.1.0-beta.2] - 2026-11-25

### Changed

- 课件路径从 `preview/<profile 相对路径>` 改为两段式 **`courses/<目录>/lessons/<课时>.html`**：嵌套课时取课时目录名（`vibe-coding/phase1-intro/lesson1-hello-world/…` → `courses/vibe-coding/lessons/lesson1-hello-world.html`），平铺取文件名；`materialHref()` 与 `sync-material.sh` 用同一套规则，`public/courses`、no-cache 上传与 gitignore 同步改

### Fixed

- 职业发展的课件预览指错目录：`course-development`（原 vibe-teaching 改名，讲"把一件你熟的事做成一门课"）→ `career-development`（职业发展入门任务：配置个人 AI、挂协作名片），两者只差一个字母，卡了


## [0.1.0-beta.1] - 2026-11-25

### Added

- 课程卡新增"预览课件 →"：有课件的四门（AI创意 / AI办公 / AI编程 / 职业发展）点开即看课件正文，**研发中的课也能被看见**——清单成为课程的第一上架地
- `scripts/sync-material.sh`：构建前从 profile 仓把课件搬进 `src/lite/public/preview/`（单一事实源在 profile，只搬 `material` 指向的目录，仓内 md 不上站）；CI 加同步步骤，preview 文件单独 no-cache 上传（固定名、内容会变）
- 课程分级记全四段：通识(大一) → 学科(大二) → 领域(大三) → 职业(大四)，段与段是先后关系；`data/profile/AGENTS.md` 同步一张分级表
- 大二"学科"段先占位（无课，注记"学科基础课，还在建设"）
- 大四新增"职业发展"课程卡（研发中，内容为 WorkBuddy 职业探索访谈入门）

### Changed

- 大四级由"职业发展"改称"职业"段，与前三段命名齐平；生产实习从"领域 · 大三"移入"职业 · 大四"——职业发展是前置（论文写作教学），生产实习是毕业论文
- 页首改为四段说明；测试覆盖四段标题、年级对应、领域三门、职业两门

## [0.1.0-alpha.4] - 2026-11-25

### Changed

- AI教学改研发中：课时已从学员端下线，计划上线到本清单（`lite.course.cloud.quanttide.com`）——卡片撤掉"去上课"入口，通识注释改"三门在学员端，AI教学研发中"
- 测试：已上线 3 / 研发中 5，补 AI教学卡无入口断言


## [0.1.0-alpha.3] - 2026-11-21

### Added

- 强制 HTTPS：证书已绑定 CDN（acme.sh 单域名，reloadcmd `~/.acme.sh/deploy-cdn-cert-course-lite.sh`），`https_force` 随本次 apply 打开，HTTP 301 到 HTTPS

## [0.1.0-alpha.2] - 2026-11-21

### Added

- 部署链路：`lite/*` tag → `.github/workflows/deploy-lite.yml`（Terraform 建站点桶 / CDN / DNS → npm ci + vite build → 分段上传 OSS → 刷 CDN），域名 `lite.course.cloud.quanttide.com`；证书为 acme.sh 单域名，reloadcmd `~/.acme.sh/deploy-cdn-cert-course-lite.sh`

## [0.1.0-alpha.1] - 2026-11-21

### Added

- 课程清单首版：全部课程按通识 / 领域分级展示——通识课程·大一（AI创意、AI办公、AI编程、AI教学）在前，领域课程·大三（知识工作、大数据导论、数据工程、生产实习）在后，两段是先后关系
- 每门课标注上线状态（已上线 / 研发中）；已上线的挂学员端入口 `lite.class.quanttide.com`，研发中的不挂
- 课程数据从 qtclass-lite 迁入（原 `online: false` 的四门隐藏课在这本清单里现形）
- React + Vite + TypeScript 骨架照 qtclass-lite；`npm test` 5 例、`npm run lint`、`npm run build` 通过
