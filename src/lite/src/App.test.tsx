import '@testing-library/jest-dom/vitest'
import { fireEvent, render, screen, within } from '@testing-library/react'
import { afterEach, describe, expect, it, vi } from 'vitest'
import App from './App'
import {
  coursePath,
  lessonPath,
  lessonRouteSlug,
  getCourse,
  getLesson,
  allCourses,
  groupByLevel,
  lessonsOf,
  type CourseList,
  type Level,
} from './courses'

/**
 * 测试清单是合成数据：业务目录来自课程服务（/courses + /courses/{id}/lessons），
 * 学年字典来自 /levels；仓里不放真目录，断言只对结构与落位规则负责。
 */
const list: CourseList = {
  courses: [
    {
      id: '6f1c1a2e-0000-4000-8000-000000000001',
      title: '示例课甲',
      name: 'demo-a',
      level: '大一',
      description: '示例摘要甲',
    },
    {
      id: '6f1c1a2e-0000-4000-8000-000000000002',
      title: '示例课乙',
      name: 'demo-b',
      level: '大二',
      description: '示例摘要乙',
    },
    {
      id: '6f1c1a2e-0000-4000-8000-000000000003',
      title: '示例课丙',
      name: 'demo-c',
      level: '研一',
      description: '示例摘要丙',
    },
  ],
  // 课时另一张表：按 courseId 挂到课上，课时 ID 是站内落位键
  lessons: [
    {
      title: '第一课（结构化正文）',
      id: 'demo-a-lesson1',
      courseId: '6f1c1a2e-0000-4000-8000-000000000001',
      content: '',
    },
    {
      title: '第二课（结构化正文）',
      id: 'demo-a-lesson2',
      courseId: '6f1c1a2e-0000-4000-8000-000000000001',
      content: '',
    },
    {
      title: '结业课',
      id: 'demo-c-lesson1',
      courseId: '6f1c1a2e-0000-4000-8000-000000000003',
      content: '',
    },
    {
      title: '待建设课时',
      courseId: '6f1c1a2e-0000-4000-8000-000000000003',
      content: '',
    },
  ],
}

// 字典故意乱序返回，页面按 sortOrder 铺开；label 缺省回退 key
const levels: Level[] = [
  { key: '研一', label: '研究生一年级', sortOrder: 5, enabled: true },
  { key: '大一', sortOrder: 1, enabled: true },
  { key: '大二', sortOrder: 2, enabled: true },
]

type Body = { ok: true; json: () => Promise<unknown> }

const body = (data: unknown): Body => ({
  ok: true,
  json: () => Promise.resolve(data),
})

/** 默认只应答课程清单；其余地址交给 handler（不给就拒绝，暴露意外请求） */
function stubFetch(handler?: (url: string) => Promise<unknown> | undefined) {
  vi.stubGlobal(
    'fetch',
    vi.fn((url: string) => {
      const path = new URL(url, 'http://localhost').pathname
      if (path === '/courses') return Promise.resolve(body(list.courses))
      if (path === '/levels') return Promise.resolve(body(levels))
      const courseLessons = path.match(/^\/courses\/([^/]+)\/lessons$/)
      if (courseLessons) {
        const courseId = decodeURIComponent(courseLessons[1])
        return Promise.resolve(body(list.lessons.filter((lesson) => lesson.courseId === courseId)))
      }
      const handled = handler?.(url)
      if (handled) return handled
      return Promise.reject(new Error(`unexpected ${url}`))
    }),
  )
}

afterEach(() => {
  vi.unstubAllGlobals()
  window.history.pushState({}, '', '/')
})

describe('课程清单', () => {
  it('按学年字典 sortOrder 分组，标题取 label ?? key', async () => {
    stubFetch()
    render(<App />)

    expect(await screen.findByRole('heading', { level: 1, name: '量潮课程云Lite' })).toBeInTheDocument()
    const headings = screen.getAllByRole('heading', { level: 2 })
    expect(headings.map((h) => h.textContent)).toEqual([
      '大一',
      '大二',
      '研究生一年级',
    ])
  })

  it('每张课程卡都给站内课程页入口，不指向外部', async () => {
    stubFetch()
    render(<App />)

    await screen.findByRole('heading', { level: 1, name: '量潮课程云Lite' })
    const links = screen.getAllByRole('link', { name: /查看课程/ })
    expect(links).toHaveLength(allCourses(list).length)
    expect(links.map((link) => link.getAttribute('href'))).toEqual(
      allCourses(list).map((course) => coursePath(course.name)),
    )
    for (const link of links) {
      expect(link.getAttribute('href')).toMatch(/^\/courses\/[^/]+$/)
      expect(link.getAttribute('href')).not.toMatch(/^https?:/)
    }
  })

  it('清单取不到时给提示，不白屏', async () => {
    vi.stubGlobal(
      'fetch',
      vi.fn(() => Promise.reject(new Error('HTTP 404'))),
    )
    render(<App />)

    expect(await screen.findByText(/课程清单没取到（HTTP 404）/)).toBeInTheDocument()
  })
})

describe('课程页', () => {
  it('列出全部课时，课时链接按 lessons/<课程>/<课时> 落位', async () => {
    stubFetch()
    window.history.pushState({}, '', coursePath('demo-a'))
    render(<App />)

    expect(await screen.findByRole('heading', { level: 1, name: '示例课甲' })).toBeInTheDocument()
    const items = screen.getAllByRole('listitem')
    expect(items).toHaveLength(2)
    const hrefs = items.map((item) => within(item).getByRole('link').getAttribute('href'))
    expect(hrefs).toEqual(
      lessonsOf(list, allCourses(list)[0]).map((lesson) => lessonPath('demo-a', lesson)),
    )
    expect(hrefs[0]).toBe('/lessons/demo-a/demo-a-lesson1')
    expect(hrefs[1]).toBe('/lessons/demo-a/demo-a-lesson2')
  })

  it('课时顺序照服务端下发，不按 ID 或标题在本端重排', async () => {
    const courseId = '6f1c1a2e-0000-4000-8000-000000000001'
    // 课程服务按课程蓝图（章序 → 章内序）下发：课时 ID 大小与顺序无关
    const ordered = [
      { title: '第三课', id: 'demo-a-lesson3', courseId, content: '' },
      { title: '第一课', id: 'demo-a-lesson1', courseId, content: '' },
      { title: '第二课', id: 'demo-a-lesson2', courseId, content: '' },
    ]
    vi.stubGlobal(
      'fetch',
      vi.fn((url: string) => {
        const path = new URL(url, 'http://localhost').pathname
        if (path === '/courses') return Promise.resolve(body(list.courses))
        if (path === '/levels') return Promise.resolve(body(levels))
        const courseLessons = path.match(/^\/courses\/([^/]+)\/lessons$/)?.[1]
        if (courseLessons) return Promise.resolve(body(courseLessons === courseId ? ordered : []))
        return Promise.reject(new Error(`unexpected ${url}`))
      }),
    )
    window.history.pushState({}, '', coursePath('demo-a'))
    render(<App />)

    expect(await screen.findByRole('heading', { level: 1, name: '示例课甲' })).toBeInTheDocument()
    const hrefs = screen
      .getAllByRole('listitem')
      .map((item) => within(item).getByRole('link').getAttribute('href'))
    expect(hrefs).toEqual([
      '/lessons/demo-a/demo-a-lesson3',
      '/lessons/demo-a/demo-a-lesson1',
      '/lessons/demo-a/demo-a-lesson2',
    ])
  })

  it('没有课时 ID 的课时只显示占位，不生成成品课件入口', async () => {
    stubFetch()
    window.history.pushState({}, '', coursePath('demo-c'))
    render(<App />)

    expect(await screen.findByRole('heading', { level: 1, name: '示例课丙' })).toBeInTheDocument()
    expect(screen.getByText('待建设课时')).toBeInTheDocument()
    expect(screen.getByText('暂无结构化正文')).toBeInTheDocument()
    expect(screen.queryByRole('link', { name: /待建设课时/ })).toBeNull()
  })

  it('课件还没上站的课程页给空态，不给课时列表', async () => {
    stubFetch()
    window.history.pushState({}, '', coursePath('demo-b'))
    render(<App />)

    expect(await screen.findByRole('heading', { level: 1, name: '示例课乙' })).toBeInTheDocument()
    expect(screen.queryAllByRole('listitem')).toHaveLength(0)
    expect(screen.getByText(/课件还没上站/)).toBeInTheDocument()
  })

  it('缺课时段的旧链接回到所属课程页，不给首页', async () => {
    stubFetch()
    window.history.pushState({}, '', '/lessons/demo-a/')
    render(<App />)

    expect(await screen.findByRole('heading', { level: 1, name: '示例课甲' })).toBeInTheDocument()
    expect(screen.queryByRole('heading', { level: 1, name: '量潮课程云Lite' })).not.toBeInTheDocument()
  })

  it('没有这个课程时给 404 空态', async () => {
    stubFetch()
    window.history.pushState({}, '', coursePath('nope'))
    render(<App />)

    expect(await screen.findByText('没有这个页面。')).toBeInTheDocument()
  })
})

describe('课时页', () => {
  it('没有结构化正文的课时不嵌成品课件，按 id 找不到时给 404', async () => {
    stubFetch()
    window.history.pushState({}, '', '/lessons/demo-c/hello-world')
    render(<App />)

    expect(await screen.findByText('没有这个页面。')).toBeInTheDocument()
    expect(document.querySelector('iframe')).toBeNull()
  })

  it('有内容实体的课时：正文、救援方案、验收都从课程服务取', async () => {
    stubFetch((url) => {
      const data = (value: unknown) => Promise.resolve(body(value))
      if (url.endsWith('/lessons/demo-a-lesson1')) {
        return data({
          id: 'demo-a-lesson1',
          courseId: 'demo-a',
          title: '第一课（结构化正文）',
          description: '走通一条从文字到作品的产线。',
          method: 'real-world',
          onFail: '按各场景救援后重做',
        })
      }
      if (url.endsWith('/lessons/demo-a-lesson1/scenes')) {
        return data([
          {
            id: 'scene-1',
            lessonId: 'demo-a-lesson1',
            title: '第一步',
            body: '把文字**视觉化**，心理活动要变成看得见的画面。',
            sortOrder: 1,
            fallback: { title: '片段太长', description: '先截取一个片段' },
          },
          {
            id: 'scene-2',
            lessonId: 'demo-a-lesson1',
            title: '第二步',
            body: '一个镜头一屏，别把三件事塞进一张图。',
            sortOrder: 2,
          },
        ])
      }
      if (url.endsWith('/lessons/demo-a-lesson1/criteria')) {
        return data([
          { id: 'cri-1', lessonId: 'demo-a-lesson1', title: '交出草稿', description: '' },
          { id: 'cri-2', lessonId: 'demo-a-lesson1', title: '遮住文字仍读得通', description: '' },
        ])
      }
      return undefined
    })
    window.history.pushState({}, '', '/lessons/demo-a/demo-a-lesson1')
    render(<App />)

    // 首屏只有第一个场景，第二个场景与验收都还没出现
    expect(await screen.findByRole('heading', { level: 1, name: '第一课（结构化正文）' })).toBeInTheDocument()
    expect(await screen.findByText('第一步')).toBeInTheDocument()
    expect(screen.getByText(/心理活动要变成看得见的画面/)).toBeInTheDocument()
    expect(screen.getByText('卡住了 · 片段太长')).toBeInTheDocument()
    expect(screen.getByText('第 1 / 2 步')).toBeInTheDocument()
    expect(screen.queryByText('第二步')).toBeNull()
    expect(screen.queryByText('这一课怎么算做完')).toBeNull()

    // 做完第一步 → 第二步
    fireEvent.click(screen.getByRole('button', { name: /做完这一步，下一步/ }))
    expect(screen.getByText('第二步')).toBeInTheDocument()
    expect(screen.queryByText('第一步')).toBeNull()
    expect(screen.getByText('第 2 / 2 步')).toBeInTheDocument()

    // 走完最后一步 → 验收标准
    fireEvent.click(screen.getByRole('button', { name: /做完这一步，看验收/ }))
    expect(screen.getByText('这一课怎么算做完')).toBeInTheDocument()
    expect(screen.getByText('交出草稿')).toBeInTheDocument()
    expect(screen.getByText('遮住文字仍读得通')).toBeInTheDocument()
    expect(screen.getByText(/判定方式：real-world/)).toBeInTheDocument()

    // 可以回退：退回第二步内容
    fireEvent.click(screen.getByRole('button', { name: /上一步/ }))
    expect(screen.getByText('第二步')).toBeInTheDocument()

    // 首课没有上一课，下一课指向同课程下一课时
    expect(screen.queryByRole('link', { name: /上一课/ })).toBeNull()
    expect(screen.getByRole('link', { name: /下一课/ })).toHaveAttribute(
      'href',
      '/lessons/demo-a/demo-a-lesson2',
    )

    // 不再嵌成品课件
    expect(document.querySelector('iframe')).toBeNull()
  })

  it('内容实体的课时：服务不可用时给提示，不白屏', async () => {
    stubFetch((url) => {
      if (url.includes('/lessons/') || url.endsWith('/scenes') || url.endsWith('/criteria')) {
        return Promise.reject(new Error('网络不通'))
      }
      return undefined
    })
    window.history.pushState({}, '', '/lessons/demo-a/demo-a-lesson1')
    render(<App />)

    expect(await screen.findByText(/课件没取到/)).toBeInTheDocument()
  })
})

describe('落位与查找', () => {
  it('课时一律按课时 ID 落位与查找', () => {
    const structured = {
      title: '第一周：四条业务线各试用一遍',
      id: 'production-internship-first-tasks',
      courseId: '6f1c1a2e-0000-4000-8000-000000000004',
      content: '',
    }
    expect(lessonRouteSlug(structured)).toBe('production-internship-first-tasks')
    expect(lessonPath('production-internship', structured)).toBe(
      '/lessons/production-internship/production-internship-first-tasks',
    )
    expect(getLesson([structured], 'production-internship-first-tasks')?.title).toBe(
      '第一周：四条业务线各试用一遍',
    )

    // 旧课件落位不再作为课时键
    const course = getCourse(list, 'demo-a')!
    const lessons = lessonsOf(list, course)
    expect(getLesson(lessons, 'lesson2')).toBeUndefined()
    expect(getLesson(lessons, 'demo-a-lesson2')?.title).toBe('第二课（结构化正文）')
    expect(getLesson(lessons, 'nope')).toBeUndefined()
  })

  it('学年字典顺序不写死：按 sortOrder 铺开，未知学年归尾、空学年归未指定', () => {
    const custom: CourseList = {
      courses: [
        { id: 'x', title: 'X', name: 'x', level: '研三', description: '' },
        { id: 'y', title: 'Y', name: 'y', level: '', description: '' },
        { id: 'z', title: 'Z', name: 'z', level: '大一', description: '' },
      ],
      lessons: [],
    }
    const groups = groupByLevel(custom, [
      { key: '研一', label: '研究生一年级', sortOrder: 5 },
      { key: '大一', sortOrder: 1 },
    ])
    expect(groups.map((group) => group.label)).toEqual(['大一', '研三', '未指定学年'])
  })
})
