/**
 * 课程清单：全部课程与课时都在这里给出入口。
 *
 * 通识课程（AI 开头）先行、领域课程在后，两者是先后关系——
 * 大致对应大一与大三。每门课一个课程页，课程页列出全部课时，课时页看课件正文。
 */

export type Track = '通识' | '学科' | '领域' | '职业'

export interface Lesson {
  /** 课时标题：课程页列表与课时页页眉用 */
  title: string
  /** 课件路径：data/profile 下的相对路径，构建时由 scripts/sync-material.sh 搬进 public/courses */
  material: string
  /**
   * 课程服务里的课时 ID（有结构化正文的课时才有）。
   * 有它就按内容实体渲染（标题/场景/救援/验收都来自服务）；没有就退回成品课件 iframe。
   */
  lessonId?: string
}

export interface Course {
  name: string
  /** 路由用的英文短名，与中文课名解耦 */
  slug: string
  track: Track
  /** 课程阶梯：入门 / 进阶 / 高阶 / 实训 */
  level: string
  audience: string
  summary: string
  modules: string[]
  /** 是否已上线 */
  online: boolean
  /** 课时：按上课顺序排列，空数组表示课件还没上站 */
  lessons: Lesson[]
}

/**
 * 课时落位：material 是 profile 仓里的相对路径，站内按 courses/<目录>/lessons/<课时> 落位。
 * 嵌套课时（如 vibe-coding/phase1-intro/lesson1-hello-world/x.html）取课时目录名，
 * 平铺课件（如 vibe-working/hello-world.html）取文件名——与 scripts/sync-material.sh 同一套规则。
 */
export function lessonSlug(material: string): string {
  const parts = material.split('/')
  return parts.length > 2 ? parts[parts.length - 2] : parts[parts.length - 1].replace(/\.html$/, '')
}

/** 课件正文地址（站内静态文件）：路径路由下必须绝对——相对路径会按当前页 URL 解析错 */
export function materialHref(material: string): string {
  return `/courses/${material.split('/')[0]}/lessons/${lessonSlug(material)}.html`
}

/** 课程页地址（不带 #，路径路由） */
export function coursePath(slug: string): string {
  return `/courses/${slug}`
}

/** 课时页地址（不带 #，路径路由；走 /lessons/ 前缀，与课件目录 /courses/<目录>/lessons/ 错开——preview 的 sirv 会把同形路径猜成 .html 课件文件） */
export function lessonPath(slug: string, material: string): string {
  return `/lessons/${slug}/${lessonSlug(material)}`
}

/** 分级：通识在前、领域在后 */
// 四段课程轴，先后关系：通识(大一) → 学科(大二) → 领域(大三) → 职业(大四)
export const tracks: { track: Track; stage: string; note: string }[] = [
  { track: '通识', stage: '大一', note: '先把 AI 当成顺手的工具：四门已上线。' },
  { track: '学科', stage: '大二', note: '学科基础课，还在建设。' },
  { track: '领域', stage: '大三', note: '对齐具体领域的课程，还在研发，上线一门翻一门。' },
  { track: '职业', stage: '大四', note: '接轨社会的两级：职业发展是前置，生产实习是毕业论文。' },
]

export const courses: Course[] = [
  {
    name: 'AI创意',
    slug: 'vibe-creating',
    track: '通识',
    level: '入门',
    audience: '想把一段文字画出来、第一次用 AI 生图的成员',
    summary:
      '完整做一部漫画：把小说视觉化改写、排 4 页 10 格分镜、一页一页磨出关键格，出完再让 AI 遮字自检、把替画面讲故事的文字精简掉，最后保存发布——先走通整条产线。',
    modules: ['视觉化改写', '分镜脚本', '逐格制作', '文字瘦身', '保存发布'],
    online: true,
    lessons: [
      {
        title: '完整制作你的第一部漫画',
        material: 'vibe-creating/lesson1-hello-world/index.html',
        lessonId: 'vibe-creating-lesson1-hello-world',
      },
      {
        title: '关键格 · 用 AI 生成你的第一张图',
        material: 'vibe-creating/lesson2-key-panel/index.html',
        lessonId: 'vibe-creating-lesson2-key-panel',
      },
    ],
  },
  {
    name: 'AI办公',
    slug: 'vibe-working',
    track: '通识',
    level: '入门',
    audience: '想让 AI 替自己跑公开网站、拿现状报告的成员',
    summary:
      '当一回总裁：发一句话让 AI 去公开网站采集部门现状，交一份能逐条核对的报告——查不到的它得老实写查不到，不许编。',
    modules: ['一句话指令', 'AI 采集', '现状报告', '验收核对'],
    online: true,
    lessons: [{ title: '总裁查岗 · 一句话摸清家底', material: 'vibe-working/hello-world.html' }],
  },
  {
    name: 'AI编程',
    slug: 'vibe-coding',
    track: '通识',
    level: '入门',
    audience: '想用 AI 把想法做成作品、不用写代码的成员',
    summary:
      '同一个游戏做四遍：做出来、改起来、创出来、推出去。每一步只用一句话指挥 AI，最后都做一次「一屏一件事」的整理——做出能发给朋友玩、打开就知道从哪开始的上线作品。',
    modules: ['照着做', '换个壳', '自己设计', '拿出去'],
    online: true,
    lessons: [
      {
        title: '照着做 · Hello World',
        material: 'vibe-coding/phase1-intro/lesson1-hello-world/lesson-1-plan.html',
      },
      {
        title: '换个壳 · 又是新游戏',
        material: 'vibe-coding/phase1-intro/lesson2-coffee-shop/lesson-2-plan.html',
      },
      {
        title: '自己设计 · 这回你说了不算',
        material: 'vibe-coding/phase1-intro/lesson3-employee/lesson-3-plan.html',
      },
      { title: '拿出去 · 给人玩', material: 'vibe-coding/phase1-intro/lesson4-brochure/lesson-4-plan.html' },
      {
        title: '门店看板 · 从游戏出发做真实的经营看板',
        material: 'vibe-coding/phase2-realworld/lesson1-store-dashboard/lesson-1-plan.html',
      },
    ],
  },
  {
    name: 'AI写作',
    slug: 'vibe-writing',
    track: '通识',
    level: '入门',
    audience: '想把脑子里的故事写成短篇、又不确定自己写得好不好的成员',
    summary:
      '三个故事，同一套方法：把一个底层营生和一个高位身份缝成一句话，再按雪花写作法扩成一段；换个壳长出第二个，在别人给的约束卡里生出第三个。接着两次复核——先换一个完全不同的模型在零上下文下盲评、评论发回原模型照改到收敛，再交给三位真人读者取交集改一轮。',
    modules: ['缝元素', '换壳', '约束卡', '盲评', '给真人读'],
    online: true,
    lessons: [
      {
        title: '缝两个元素，压成一句话',
        material: 'vibe-writing/phase1-intro/lesson1-one-line-theme/index.html',
      },
      {
        title: '换个壳，又是新故事',
        material: 'vibe-writing/phase1-intro/lesson2-new-shell/index.html',
      },
      {
        title: '这回，你说了不算',
        material: 'vibe-writing/phase1-intro/lesson3-within-constraints/index.html',
      },
      {
        title: '换个模型，盲评一遍',
        material: 'vibe-writing/phase1-intro/lesson4-cross-model-review/index.html',
      },
      {
        title: '拿出去，给人读',
        material: 'vibe-writing/phase1-intro/lesson5-readers/index.html',
      },
    ],
  },
  {
    name: '知识工作',
    slug: 'knowledge-work',
    track: '领域',
    level: '入门',
    audience: '新同学、实习生、业务协作成员',
    summary: '建立文档、信息收集、结构化表达和复盘的基本工作习惯。',
    modules: ['文档即资产', '信息收集与整理', '知识输出'],
    online: false,
    lessons: [],
  },
  {
    name: '大数据导论',
    slug: 'big-data-intro',
    track: '领域',
    level: '进阶',
    audience: '数据岗位入门、业务分析协作成员',
    summary: '理解数据采集、治理、分析和应用的基本链路。',
    modules: ['数据资产', '分析流程', '业务指标'],
    online: false,
    lessons: [],
  },
  {
    name: '数据工程',
    slug: 'data-engineering',
    track: '领域',
    level: '高阶',
    audience: '数据工程、平台建设和交付实施成员',
    summary: '面向真实项目的数据建模、管道、质量和交付规范。',
    modules: ['数据建模', '工程管道', '质量与运维'],
    online: false,
    lessons: [],
  },
  {
    name: '课程研发',
    slug: 'course-development',
    track: '领域',
    level: '入门',
    audience: '会做一件事、有人想学，但没学过教学法的成员',
    summary:
      '不用教龄不用证书：挑一件你熟的事，拆成几步，每步写清「做完你会看到」，生成自己的课程闯关图——做一遍就做出来了。',
    modules: ['想一件事', '拆成几步', '做完你会看到', '生成课程图'],
    online: false,
    lessons: [{ title: '把一件你熟的事做成一门课', material: 'course-development/hello-world.html' }],
  },
  {
    name: '职业发展',
    slug: 'career-development',
    track: '职业',
    level: '入门',
    audience: '即将接轨社会、想让对的搭档找到自己的成员',
    summary:
      '打开 WorkBuddy 答一次职业探索访谈，10 分钟拿到协作名片与简介短签，挂进飞书简介和公共索引——先被找到，再去做交付。',
    modules: ['职业探索访谈', '协作名片', '简介短签', '挂进公共索引'],
    online: false,
    lessons: [
      { title: '配置你的个人 AI 并挂出协作名片', material: 'career-development/hello-world.html' },
    ],
  },
  {
    name: '生产实习',
    slug: 'production-internship',
    track: '职业',
    level: '实训',
    audience: '公司内部培训、实训基地学员',
    summary: '以微型创业和真实交付为牵引，完成学习、Demo、进度和立项闭环。',
    modules: ['理解业务', '识别机会', '验证 Demo', '提交立项'],
    online: false,
    lessons: [
      {
        title: '使用量潮第二大脑',
        material: 'production-internship/lesson1-second-brain/index.html',
        lessonId: 'production-internship-lesson1-second-brain',
      },
    ],
  },
]

export function getCourse(slug: string): Course | undefined {
  return courses.find((course) => course.slug === slug)
}

/** 按路由里的课时 slug 找课时；找不到返回 undefined */
export function getLesson(course: Course, lessonSlugValue: string): Lesson | undefined {
  return course.lessons.find((item) => lessonSlug(item.material) === lessonSlugValue)
}
