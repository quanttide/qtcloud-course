import '@testing-library/jest-dom/vitest'
import { fireEvent, render, screen, within } from '@testing-library/react'
import { afterEach, describe, expect, it, vi } from 'vitest'
import App from './App'
import {
  coursePath,
  lessonPath,
  contentHref,
  lessonSlug,
  getCourse,
  getLesson,
  allCourses,
  lessonsOf,
  type CourseList,
} from './courses'

/**
 * 测试清单是合成数据：业务目录来自课程服务（/courses + /courses/{id}/lessons），
 * 仓里不放真目录；断言只对结构与落位规则负责。
 */
const list: CourseList = {
  courses: [
    {
      id: '6f1c1a2e-0000-4000-8000-000000000001',
      title: '示例课甲',
      name: 'demo-a',
      level: '通识',
      description: '示例摘要甲',
    },
    {
      id: '6f1c1a2e-0000-4000-8000-000000000002',
      title: '示例课乙',
      name: 'demo-b',
      level: '学科',
      description: '示例摘要乙',
    },
    {
      id: '6f1c1a2e-0000-4000-8000-000000000003',
      title: '示例课丙',
      name: 'demo-c',
      level: '职业',
      description: '示例摘要丙',
    },
  ],
  // 课时另一张表：按 courseId 挂到课上
  lessons: [
    {
      title: '第一课（走课程服务）',
      id: 'demo-a-lesson1',
      courseId: '6f1c1a2e-0000-4000-8000-000000000001',
      content: 'demo-a/phase1/lesson1/index.html',
    },
    {
      title: '第二课（成品课件）',
      courseId: '6f1c1a2e-0000-4000-8000-000000000001',
      content: 'demo-a/phase1/lesson2/index.html',
    },
    {
      title: '结业课',
      courseId: '6f1c1a2e-0000-4000-8000-000000000003',
      content: 'demo-c/hello-world.html',
    },
  ],
}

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
  it('通识在前、职业在后，四段各成一级', async () => {
    stubFetch()
    render(<App />)

    expect(await screen.findByRole('heading', { level: 1, name: '量潮课程云Lite' })).toBeInTheDocument()
    const headings = screen.getAllByRole('heading', { level: 2 })
    expect(headings.map((h) => h.textContent)).toEqual([
      '通识',
      '学科',
      '职业',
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
      lessonsOf(list, allCourses(list)[0]).map((lesson) => lessonPath('demo-a', lesson.content)),
    )
    expect(hrefs[0]).toBe('/lessons/demo-a/lesson1')
    expect(hrefs[1]).toBe('/lessons/demo-a/lesson2')
  })

  it('课件还没上站的课程页给空态，不给课时列表', async () => {
    stubFetch()
    window.history.pushState({}, '', coursePath('demo-b'))
    render(<App />)

    expect(await screen.findByRole('heading', { level: 1, name: '示例课乙' })).toBeInTheDocument()
    expect(screen.queryAllByRole('listitem')).toHaveLength(0)
    expect(screen.getByText(/课件还没上站/)).toBeInTheDocument()
  })

  it('没有这个课程时给 404 空态', async () => {
    stubFetch()
    window.history.pushState({}, '', coursePath('nope'))
    render(<App />)

    expect(await screen.findByText('没有这个页面。')).toBeInTheDocument()
  })
})

describe('课时页', () => {
  it('没有 id 的课时嵌成品课件，并能回课程页与清单', async () => {
    stubFetch()
    window.history.pushState({}, '', lessonPath('demo-c', 'demo-c/hello-world.html'))
    render(<App />)

    expect(await screen.findByRole('heading', { level: 1, name: /结业课/ })).toBeInTheDocument()
    const frame = screen.getByTitle(/结业课/) as HTMLIFrameElement
    expect(frame.tagName).toBe('IFRAME')
    expect(frame.getAttribute('src')).toBe('/courses/demo-c/lessons/hello-world.html')

    expect(screen.getByRole('link', { name: '课程清单' }).getAttribute('href')).toBe('/')
    expect(screen.getByRole('link', { name: '示例课丙' }).getAttribute('href')).toBe('/courses/demo-c')
    expect(screen.getByRole('link', { name: /新窗口打开课件/ })).toHaveAttribute(
      'href',
      '/courses/demo-c/lessons/hello-world.html',
    )
  })

  it('有内容实体的课时：正文、救援方案、验收都从课程服务取', async () => {
    stubFetch((url) => {
      const data = (value: unknown) => Promise.resolve(body(value))
      if (url.endsWith('/lessons/demo-a-lesson1')) {
        return data({
          id: 'demo-a-lesson1',
          courseId: 'demo-a',
          title: '第一课（走课程服务）',
          description: '走通一条从文字到作品的产线。',
          method: 'real-world',
          onFail: '按各场景救援后重做',
        })
      }
      if (url.endsWith('/scenes')) {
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
      if (url.endsWith('/criteria')) {
        return data([
          { id: 'cri-1', lessonId: 'demo-a-lesson1', title: '交出草稿', description: '' },
          { id: 'cri-2', lessonId: 'demo-a-lesson1', title: '遮住文字仍读得通', description: '' },
        ])
      }
      return undefined
    })
    window.history.pushState({}, '', '/lessons/demo-a/lesson1')
    render(<App />)

    // 首屏只有第一个场景，第二个场景与验收都还没出现
    expect(await screen.findByRole('heading', { level: 1, name: '第一课（走课程服务）' })).toBeInTheDocument()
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
    window.history.pushState({}, '', '/lessons/demo-a/lesson1')
    render(<App />)

    expect(await screen.findByText(/课件没取到/)).toBeInTheDocument()
  })
})

describe('落位与查找', () => {
  it('落位规则：平铺取文件名，嵌套取课时目录名', () => {
    expect(lessonSlug('demo-b/hello-world.html')).toBe('hello-world')
    expect(lessonSlug('demo-a/phase1/lesson1/index.html')).toBe('lesson1')
    expect(lessonSlug('demo-a/phase2/realworld/lesson3/index.html')).toBe('lesson3')
    expect(contentHref('demo-b/hello-world.html')).toBe('/courses/demo-b/lessons/hello-world.html')
    expect(contentHref('demo-a/phase1/lesson1/index.html')).toBe(
      '/courses/demo-a/lessons/lesson1.html',
    )
  })

  it('按 name 找课程与课时', () => {
    expect(getCourse(list, 'demo-a')?.title).toBe('示例课甲')
    expect(getCourse(list, 'nope')).toBeUndefined()

    const course = getCourse(list, 'demo-a')!
    const lessons = lessonsOf(list, course)
    expect(lessons).toHaveLength(2)
    expect(getLesson(lessons, 'lesson2')?.title).toBe('第二课（成品课件）')
    expect(getLesson(lessons, 'nope')).toBeUndefined()
  })
})
