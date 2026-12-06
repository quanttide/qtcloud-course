# CHANGELOG

## [0.1.0-beta.11] - 2026-12-06

### Added

- **上架「AI写作」课程（通识类 · 大一）**：课程清单第四门通识课，slug `vibe-writing`，五个课时全部可点开看课件
- 五课时与 AI编程同构、各讲一个不同故事：
  - 第 1 课「缝两个元素，压成一句话」——把底层营生与高位身份缝成开局，压进 25 字，再用雪花写作法扩成一段
  - 第 2 课「换个壳，又是新故事」——骨架不动，换营生、身份落差、那套规则，长出第二个故事
  - 第 3 课「这回，你说了不算」——领约束卡（平台／字数／类型／读者／禁忌）再生一个，AI 只做合规审查不给改写
  - 第 4 课「换个模型，盲评一遍」——模型 A 写、模型 B 零上下文盲评、评论发回 A 照改，两轮无新问题即收敛；只有一家模型时按降级做法跑满三轮并注明
  - 第 5 课「拿出去，给人读」——三位真人读者、三个问题、取交集改一轮，公开发一次
- 课件正文在 profile 仓 `data/profile/vibe-writing/phase1-intro/<课时>/index.html`，含可复制提示词；课时页内嵌渲染，不跳外部

### Changed

- 通识分级说明从「三门已上线」改为「四门已上线」
- 课程清单页脚版本行（承接上一版 Unreleased）：学员站与课程站点各自版本取自 `scripts/gen-versions.mjs`，与课程站点同源

## [Unreleased]

### Added

- 课程清单页脚加版本行：学员站与课程站点各自版本取自 `scripts/gen-versions.mjs` 生成的同名数据文件，与课程站点同源；并回指 https://course.cloud.quanttide.com/

## [0.1.0-beta.10] - 2026-12-05

### Changed

- 「整理设计：一屏一件事」补齐到全部课时：AI创意两课（重排分镜一页一件事、收焦点一张图只讲一件事）、职场入门（查岗简报一屏一个判断、名片一眼看出该不该找）、课程开发（课程图一屏只讲一关）都已加，连同上一版的 AI编程五课，站上每一课都有这一步
- 其余课时（飞书协作、GitHub 协作、第二大脑、Zed 环境搭建）的课时数据同样加了场景，走课程服务正文渲染，见课程服务数据

## [0.1.0-beta.9] - 2026-12-05

### Fixed

- 整理设计阶段的学生活动文案与验收条数对齐：正文写「做完对一遍四条」，末尾学生活动仍写「按三条对一遍」

## [0.1.0-beta.8] - 2026-12-05

### Changed

- AI编程课五个课时都新增一步**整理设计：一屏一件事**——课时 1-3 与门店看板在实操（或拆解设计）之后插 5 分钟阶段，课时 4「拿出去」在课外执行的「做册」后加「排册」；五个课时各补一条验收
- 新增这一步针对的是产物界面普遍一屏塞满：按渐进式披露，像拍电影一样把访问路径分成有先后的几幕，一屏只讲一件事、只留一个主按钮，不加新功能只重排。给 AI 的原话固定成模板，学生可直接复制
- AI编程 `summary` 补上「一屏一件事」这层——四遍做完都要收拾一遍界面

## [0.1.0-beta.7] - 2026-12-05

### Added

- 课时正文接入课程服务（provider）：有内容实体的课时改为按实体渲染——标题、每个场景的正文、卡住时的救援方案、场景级与课时级验收标准、判定方式与失败处置，全部来自 API；没有结构化源的成品课件仍整页嵌入（iframe），站上两种形态并存
- `src/api.ts`（provider 客户端，`VITE_API_BASE` 构建期注入）与 `Markdown.tsx`（极简渲染：标题/段落/列表/粗体/行内代码，不引第三方渲染器）
- 生产实习挂上 profile 里已有的课时「使用量潮第二大脑」（此前课程页长期是空态）
- 加载中与取不到两种状态都有提示，不白屏

### Changed

- 课时数据加 `lessonId`：指向课程服务里的课时 ID（`<课程目录>-<课时目录>`），由它决定走实体渲染还是嵌成品课件

## [0.1.0-beta.6] - 2026-12-05

### Added

- AI创意 · 课时1「完整制作你的第一部漫画」新增第 4 步**文字检查与精简**：AI 默认出图是文字配图，出完图强制它再想一轮——遮住画面文字看故事还读不读得通，字幕旁白删掉、对话压成一句；场景重排为 5 步（保存与发布变 Scene 5），验收标准补一条
- 课程数据 AI创意 `summary`/`modules` 同步为五步（补「文字瘦身」）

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

- 取消引用学员端（qtclass）：删掉 `LITE_URL` 与「去上课 →」外链，课程卡改为「查看课程（N 课时）→」站内入口；课程页对课件还没上站的课给空态

## [0.1.0-beta.3] - 2026-12-02

### Added

- 课时 1（AI编程 · 照着做 Hello World）新增 26 秒竖版引导视频：课件页面顶部多一块播放器，课件 `assets/` 随 `sync-material.sh` 一并上站（竖版 1080×1920，可投屏，也可直接发到学员自己的账号）

### Changed

- AI教学改名**课程研发**，从通识 · 大一移到**领域 · 大三**：内容本就是「把一件你熟的事做成一门课」，与 `course-development` 课件（原 vibe-teaching 改名）对上，卡片挂预览
- 通识注记改「三门都在学员端」；README 分级表同步


## [0.1.0-beta.2] - 2026-11-25

### Changed

- 课件路径从 `preview/<profile 相对路径>` 改为两段式 **`courses/<目录>/lessons/<课时>.html`**：嵌套课时取课时目录名（`vibe-coding/phase1-intro/lesson1-hello-world/…` → `courses/vibe-coding/lessons/lesson1-hello-world.html`），平铺取文件名；`materialHref()` 与 `sync-material.sh` 用同一套规则，`public/courses`、no-cache 上传与 gitignore 同步改

### Fixed

- 职业发展的课件预览指错目录：`course-development`（原 vibe-teaching 改名，讲「把一件你熟的事做成一门课」）→ `career-development`（职业发展入门任务：配置个人 AI、挂协作名片），两者只差一个字母，卡了


## [0.1.0-beta.1] - 2026-11-25

### Added

- 课程卡新增「预览课件 →」：有课件的四门（AI创意 / AI办公 / AI编程 / 职业发展）点开即看课件正文，**研发中的课也能被看见**——清单成为课程的第一上架地
- `scripts/sync-material.sh`：构建前从 profile 仓把课件搬进 `src/lite/public/preview/`（单一事实源在 profile，只搬 `material` 指向的目录，仓内 md 不上站）；CI 加同步步骤，preview 文件单独 no-cache 上传（固定名、内容会变）
- 课程分级记全四段：通识(大一) → 学科(大二) → 领域(大三) → 职业(大四)，段与段是先后关系；`data/profile/AGENTS.md` 同步一张分级表
- 大二「学科」段先占位（无课，注记"学科基础课，还在建设"）
- 大四新增「职业发展」课程卡（研发中，内容为 WorkBuddy 职业探索访谈入门）

### Changed

- 大四级由「职业发展」改称「职业」段，与前三段命名齐平；生产实习从「领域 · 大三」移入「职业 · 大四」——职业发展是前置（论文写作教学），生产实习是毕业论文
- 页首改为四段说明；测试覆盖四段标题、年级对应、领域三门、职业两门

## [0.1.0-alpha.4] - 2026-11-25

### Changed

- AI教学改研发中：课时已从学员端下线，计划上线到本清单（`lite.course.cloud.quanttide.com`）——卡片撤掉「去上课」入口，通识注释改「三门在学员端，AI教学研发中」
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
