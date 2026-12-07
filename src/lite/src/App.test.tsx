import '@testing-library/jest-dom/vitest'
import { fireEvent, render, screen, within } from '@testing-library/react'
import { afterEach, describe, expect, it, vi } from 'vitest'
import App from './App'
import { courses, tracks, coursePath, lessonPath, materialHref, lessonSlug } from './courses'

afterEach(() => {
  window.history.pushState({}, '', '/')
})

describe('课程清单', () => {
  it('通识在前、领域在后，各成一级', () => {
    render(<App />)

    const headings = screen.getAllByRole('heading', { level: 2 })
    expect(headings.map((h) => h.textContent)).toEqual([
      '通识课程 · 大一',
      '学科课程 · 大二',
      '领域课程 · 大三',
      '职业课程 · 大四',
    ])
    expect(tracks.map((t) => t.track)).toEqual(['通识', '学科', '领域', '职业'])
    expect(tracks.map((t) => t.stage)).toEqual(['大一', '大二', '大三', '大四'])
  })

  it('每门课都标上线状态', () => {
    render(<App />)

    expect(screen.getAllByText('已上线')).toHaveLength(5)
    expect(screen.getAllByText('研发中')).toHaveLength(5)
  })

  it('通识顺序：AI创意 → AI办公 → AI编程 → AI写作（AI教学已改课程研发，移到领域）', () => {
    const names = courses
      .filter((course) => course.track === '通识')
      .map((course) => course.name)

    expect(names).toEqual(['AI创意', 'AI办公', 'AI编程', 'AI写作'])
  })

  it('每张课程卡都给站内课程页入口，不再指向学员端（qtclass）', () => {
    render(<App />)

    const links = screen.getAllByRole('link', { name: /查看课程/ })
    expect(links).toHaveLength(courses.length)
    expect(links.map((link) => link.getAttribute('href'))).toEqual(
      courses.map((course) => coursePath(course.slug)),
    )
    for (const link of links) {
      expect(link.getAttribute('href')).toMatch(/^\/courses\/[^/]+$/)
      expect(link.getAttribute('href')).not.toMatch(/^https?:/)
    }
  })

  it('AI编程课程页列出全部 5 个课时，课时链接按 courses/<目录>/lessons/<课时> 落位', () => {
    window.history.pushState({}, '', coursePath('vibe-coding'))
    render(<App />)

    expect(screen.getByRole('heading', { level: 1, name: 'AI编程' })).toBeInTheDocument()

    const items = screen.getAllByRole('listitem')
    expect(items).toHaveLength(5)
    const hrefs = items.map((item) => within(item).getByRole('link').getAttribute('href'))
    expect(hrefs).toEqual(
      courses
        .find((course) => course.slug === 'vibe-coding')!
        .lessons.map((lesson) => lessonPath('vibe-coding', lesson.material)),
    )

    // 嵌套课时取课时目录名，不带 phase 层；正文地址与落位同一套规则
    const lesson1 = materialHref(
      'vibe-coding/phase1-intro/lesson1-hello-world/lesson-1-plan.html',
    )
    expect(lesson1).toBe('/courses/vibe-coding/lessons/lesson1-hello-world.html')
    expect(
      materialHref('vibe-coding/phase2-realworld/lesson1-store-dashboard/lesson-1-plan.html'),
    ).toBe('/courses/vibe-coding/lessons/lesson1-store-dashboard.html')
    expect(hrefs[0]).toBe('/lessons/vibe-coding/lesson1-hello-world')
  })

  it('AI创意课程页列出 6 个课时，AI办公列出 5 个', () => {
    window.history.pushState({}, '', coursePath('vibe-creating'))
    const { unmount } = render(<App />)

    expect(screen.getAllByRole('listitem')).toHaveLength(6)
    expect(
      within(screen.getAllByRole('listitem')[1]).getByRole('link').getAttribute('href'),
    ).toBe('/lessons/vibe-creating/lesson2-key-panel')
    expect(
      within(screen.getAllByRole('listitem')[2]).getByRole('link').getAttribute('href'),
    ).toBe('/lessons/vibe-creating/lesson3-readers')
    // 课时2.1~2.3 在阶段 2：嵌套路径取课时目录名
    expect(
      within(screen.getAllByRole('listitem')[3]).getByRole('link').getAttribute('href'),
    ).toBe('/lessons/vibe-creating/lesson1-show-not-tell')
    expect(
      within(screen.getAllByRole('listitem')[4]).getByRole('link').getAttribute('href'),
    ).toBe('/lessons/vibe-creating/lesson2-emotion-variants')
    expect(
      within(screen.getAllByRole('listitem')[5]).getByRole('link').getAttribute('href'),
    ).toBe('/lessons/vibe-creating/lesson3-external-check')
    unmount()

    window.history.pushState({}, '', coursePath('vibe-working'))
    render(<App />)
    expect(screen.getAllByRole('listitem')).toHaveLength(5)
    expect(
      within(screen.getAllByRole('listitem')[0]).getByRole('link').getAttribute('href'),
    ).toBe('/lessons/vibe-working/lesson1-competitive-ad-teardown')
    expect(
      within(screen.getAllByRole('listitem')[4]).getByRole('link').getAttribute('href'),
    ).toBe('/lessons/vibe-working/lesson5-pitch-to-insider')
  })

  it('课件还没上站的课程页给空态，不给课时列表', () => {
    window.history.pushState({}, '', coursePath('big-data-intro'))
    render(<App />)

    expect(screen.getByRole('heading', { level: 1, name: '大数据导论' })).toBeInTheDocument()
    expect(screen.queryAllByRole('listitem')).toHaveLength(0)
    expect(screen.getByText(/课件还没上站/)).toBeInTheDocument()
  })

  it('课时页嵌入课件正文，并能回课程页与清单', () => {
    window.history.pushState(
      {},
      '',
      lessonPath('career-development', 'career-development/hello-world.html'),
    )
    render(<App />)

    expect(screen.getByRole('heading', { level: 1, name: /配置你的个人 AI/ })).toBeInTheDocument()

    const frame = screen.getByTitle(/配置你的个人 AI/) as HTMLIFrameElement
    expect(frame.tagName).toBe('IFRAME')
    expect(frame.getAttribute('src')).toBe('/courses/career-development/lessons/hello-world.html')

    expect(screen.getByRole('link', { name: '课程清单' }).getAttribute('href')).toBe('/')
    expect(
      screen.getByRole('link', { name: '职业发展' }).getAttribute('href'),
    ).toBe('/courses/career-development')
    expect(screen.getByRole('link', { name: /新窗口打开课件/ })).toHaveAttribute(
      'href',
      '/courses/career-development/lessons/hello-world.html',
    )
  })

  it('有内容实体的课时：正文、救援方案、验收都从课程服务取', async () => {
    vi.stubGlobal(
      'fetch',
      vi.fn((url: string) => {
        const body = (data: unknown) => Promise.resolve({ ok: true, json: () => Promise.resolve(data) })
        if (url.endsWith('/lessons/vibe-creating-lesson1-hello-world')) {
          return body({
            id: 'vibe-creating-lesson1-hello-world',
            courseId: 'vibe-creating',
            title: '完整制作你的第一部漫画',
            description: '走通一条从文字到作品的产线。',
            method: 'real-world',
            onFail: '按各场景救援后重做',
          })
        }
        if (url.endsWith('/scenes')) {
          return body([
            {
              id: 'scene-1',
              lessonId: 'vibe-creating-lesson1-hello-world',
              title: '小说视觉化改写',
              body: '把文字**视觉化**，心理活动要变成看得见的画面。',
              sortOrder: 1,
              fallback: { title: '片段太长', description: '先截取一个片段' },
            },
            {
              id: 'scene-2',
              lessonId: 'vibe-creating-lesson1-hello-world',
              title: '按镜头切分',
              body: '一个镜头一屏，别把三件事塞进一张图。',
              sortOrder: 2,
            },
          ])
        }
        if (url.endsWith('/criteria')) {
          return body([
            { id: 'cri-1', lessonId: 'vibe-creating-lesson1-hello-world', title: '完成一部漫画草稿', description: '' },
            { id: 'cri-2', lessonId: 'vibe-creating-lesson1-hello-world', title: '遮住文字仍读得通', description: '' },
          ])
        }
        return Promise.reject(new Error(`unexpected ${url}`))
      }),
    )

    window.history.pushState({}, '', '/lessons/vibe-creating/lesson1-hello-world')
    render(<App />)

    // 首屏只有第一个场景，第二个场景与验收都还没出现
    expect(await screen.findByRole('heading', { level: 1, name: '完整制作你的第一部漫画' })).toBeInTheDocument()
    expect(await screen.findByText('小说视觉化改写')).toBeInTheDocument()
    expect(screen.getByText(/心理活动要变成看得见的画面/)).toBeInTheDocument()
    expect(screen.getByText('卡住了 · 片段太长')).toBeInTheDocument()
    expect(screen.getByText('第 1 / 2 步')).toBeInTheDocument()
    expect(screen.queryByText('按镜头切分')).toBeNull()
    expect(screen.queryByText('这一课怎么算做完')).toBeNull()

    // 做完第一步 → 第二步
    fireEvent.click(screen.getByRole('button', { name: /做完这一步，下一步/ }))
    expect(screen.getByText('按镜头切分')).toBeInTheDocument()
    expect(screen.queryByText('小说视觉化改写')).toBeNull()
    expect(screen.getByText('第 2 / 2 步')).toBeInTheDocument()

    // 走完最后一步 → 验收标准
    fireEvent.click(screen.getByRole('button', { name: /做完这一步，看验收/ }))
    expect(screen.getByText('这一课怎么算做完')).toBeInTheDocument()
    expect(screen.getByText('完成一部漫画草稿')).toBeInTheDocument()
    expect(screen.getByText('遮住文字仍读得通')).toBeInTheDocument()
    expect(screen.getByText(/判定方式：real-world/)).toBeInTheDocument()

    // 可以回退：退回第二步内容
    fireEvent.click(screen.getByRole('button', { name: /上一步/ }))
    expect(screen.getByText('按镜头切分')).toBeInTheDocument()

    // 不再嵌成品课件
    expect(document.querySelector('iframe')).toBeNull()
    vi.unstubAllGlobals()
  })

  it('内容实体的课时：服务不可用时给提示，不白屏', async () => {
    vi.stubGlobal('fetch', vi.fn(() => Promise.reject(new Error('网络不通'))))
    window.history.pushState({}, '', '/lessons/vibe-creating/lesson1-hello-world')
    render(<App />)

    expect(await screen.findByText(/课件没取到/)).toBeInTheDocument()
    vi.unstubAllGlobals()
  })

  it('落位规则：平铺取文件名，嵌套取课时目录名', () => {
    expect(lessonSlug('vibe-working/hello-world.html')).toBe('hello-world')
    expect(lessonSlug('vibe-creating/lesson1-hello-world/index.html')).toBe('lesson1-hello-world')
    expect(lessonSlug('vibe-coding/phase1-intro/lesson2-coffee-shop/lesson-2-plan.html')).toBe(
      'lesson2-coffee-shop',
    )
    expect(materialHref('vibe-working/hello-world.html')).toBe(
      '/courses/vibe-working/lessons/hello-world.html',
    )
  })

  it('生产实习按四周 Phase 上线，课件未上站时课程页给空态', () => {
    const course = courses.find((item) => item.slug === 'production-internship')!
    expect(course.online).toBe(true)
    expect(course.modules).toEqual(['测评与记录', '提案', '贡献', '外部反馈'])
    expect(course.lessons).toEqual([])

    window.history.pushState({}, '', '/courses/production-internship')
    render(<App />)
    expect(screen.getByRole('heading', { level: 1, name: '生产实习' })).toBeInTheDocument()
    expect(screen.getByText(/四周合成一个 Phase/)).toBeInTheDocument()
  })

  it('大数据导论移到大二，领域只剩三门', () => {
    const discipline = courses.filter((course) => course.track === '学科')
    expect(discipline.map((course) => course.name)).toEqual(['大数据导论'])

    const domain = courses.filter((course) => course.track === '领域')
    expect(domain.map((course) => course.name)).toEqual(['知识工作', '数据工程', '课程研发'])

    // 大四接轨社会：职业发展是前置，生产实习是毕业论文
    const senior = courses.filter((course) => course.track === '职业')
    expect(senior.map((course) => course.name)).toEqual(['职业发展', '生产实习'])
  })
})
