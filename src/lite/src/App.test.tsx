import '@testing-library/jest-dom/vitest'
import { fireEvent, render, screen, within } from '@testing-library/react'
import { afterEach, describe, expect, it, vi } from 'vitest'
import App from './App'
import {
  coursePath,
  lessonPath,
  materialHref,
  lessonSlug,
  getCourse,
  getLesson,
  type Catalog,
} from './courses'

/**
 * 测试清单是合成数据：业务目录放在学员站桶的 /catalog.json，仓里不放真目录。
 * 断言只对结构与落位规则负责，具体哪门课上线去问 OSS 上那份对象。
 */
const catalog: Catalog = {
  tracks: [
    { track: '通识', stage: '大一', note: '通识说明' },
    { track: '学科', stage: '大二', note: '学科说明' },
    { track: '领域', stage: '大三', note: '领域说明' },
    { track: '职业', stage: '大四', note: '职业说明' },
  ],
  courses: [
    {
      name: '示例课甲',
      slug: 'demo-a',
      track: '通识',
      level: '入门',
      audience: '示例读者',
      summary: '示例摘要甲',
      modules: ['模块一', '模块二'],
      online: true,
      lessons: [
        {
          title: '第一课（走课程服务）',
          material: 'demo-a/phase1/lesson1/index.html',
          lessonId: 'demo-a-lesson1',
        },
        { title: '第二课（成品课件）', material: 'demo-a/phase1/lesson2/index.html' },
      ],
    },
    {
      name: '示例课乙',
      slug: 'demo-b',
      track: '通识',
      level: '进阶',
      audience: '示例读者',
      summary: '示例摘要乙',
      modules: ['模块一'],
      online: false,
      lessons: [],
    },
    {
      name: '示例课丙',
      slug: 'demo-c',
      track: '职业',
      level: '实训',
      audience: '示例读者',
      summary: '示例摘要丙',
      modules: ['模块一'],
      online: true,
      lessons: [{ title: '结业课', material: 'demo-c/hello-world.html' }],
    },
  ],
}

type Body = { ok: true; json: () => Promise<unknown> }

const body = (data: unknown): Body => ({
  ok: true,
  json: () => Promise.resolve(data),
})

/** 默认只应答清单；其余地址交给 handler（不给就拒绝，暴露意外请求） */
function stubFetch(handler?: (url: string) => Promise<unknown> | undefined) {
  vi.stubGlobal(
    'fetch',
    vi.fn((url: string) => {
      if (url.endsWith('/catalog.json')) return Promise.resolve(body(catalog))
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

    expect(await screen.findByRole('heading', { level: 1, name: '量潮课程云 · 课程清单' })).toBeInTheDocument()
    const headings = screen.getAllByRole('heading', { level: 2 })
    expect(headings.map((h) => h.textContent)).toEqual([
      '通识课程 · 大一',
      '学科课程 · 大二',
      '领域课程 · 大三',
      '职业课程 · 大四',
    ])
  })

  it('每门课都标上线状态', async () => {
    stubFetch()
    render(<App />)

    await screen.findByRole('heading', { level: 1, name: '量潮课程云 · 课程清单' })
    expect(screen.getAllByText('已上线')).toHaveLength(2)
    expect(screen.getAllByText('研发中')).toHaveLength(1)
  })

  it('每张课程卡都给站内课程页入口，不指向外部', async () => {
    stubFetch()
    render(<App />)

    await screen.findByRole('heading', { level: 1, name: '量潮课程云 · 课程清单' })
    const links = screen.getAllByRole('link', { name: /查看课程/ })
    expect(links).toHaveLength(catalog.courses.length)
    expect(links.map((link) => link.getAttribute('href'))).toEqual(
      catalog.courses.map((course) => coursePath(course.slug)),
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
      catalog.courses[0].lessons.map((lesson) => lessonPath('demo-a', lesson.material)),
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
  it('没有 lessonId 的课时嵌成品课件，并能回课程页与清单', async () => {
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
    expect(materialHref('demo-b/hello-world.html')).toBe('/courses/demo-b/lessons/hello-world.html')
    expect(materialHref('demo-a/phase1/lesson1/index.html')).toBe(
      '/courses/demo-a/lessons/lesson1.html',
    )
  })

  it('按 slug 找课程与课时', () => {
    expect(getCourse(catalog, 'demo-a')?.name).toBe('示例课甲')
    expect(getCourse(catalog, 'nope')).toBeUndefined()

    const course = getCourse(catalog, 'demo-a')!
    expect(getLesson(course, 'lesson2')?.title).toBe('第二课（成品课件）')
    expect(getLesson(course, 'nope')).toBeUndefined()
  })
})
