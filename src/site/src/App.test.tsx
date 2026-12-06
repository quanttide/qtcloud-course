import { describe, it, expect, afterEach } from 'vitest'
import { render, screen, cleanup } from '@testing-library/react'
import '@testing-library/jest-dom/vitest'
import App from './App'
import courses from './data/courses.json'
import versions from './data/versions.json'

describe('课程云官网', () => {
  it('两节正文：课程册、内容怎么走', () => {
    render(<App />)
    expect(screen.getByRole('heading', { level: 1, name: /量潮课程云/ })).toBeInTheDocument()
    const h2s = screen.getAllByRole('heading', { level: 2 }).map((el) => el.textContent)
    expect(h2s).toEqual(['课程册', '内容怎么走'])
  })

  it('主行动只有一个：进去看课', () => {
    render(<App />)
    const primary = screen.getAllByRole('link').filter((a) => a.className === 'primary')
    expect(primary).toHaveLength(1)
    expect(primary[0]).toHaveAttribute('href', 'https://lite.course.cloud.quanttide.com/')
  })

  it('课程册逐门列，行数与课程数一致', () => {
    const { container } = render(<App />)
    expect(container.querySelectorAll('.row')).toHaveLength(courses.courses.length)
    for (const c of courses.courses) {
      expect(screen.getByText(c.name)).toBeInTheDocument()
    }
  })

  it('学员站有课时才给链接，并写出它自己的课时数', () => {
    render(<App />)
    const on = courses.courses.filter((c) => c.liteLessons > 0)
    const off = courses.courses.filter((c) => c.liteLessons === 0)
    const links = screen.getAllByRole('link', { name: /^学员站 \d+ 课时 →$/ })
    expect(links).toHaveLength(on.length)
    expect(links[0]).toHaveAttribute('href', expect.stringContaining('lite.course.cloud.quanttide.com/courses/'))
    expect(screen.getAllByText('学员站没挂课时')).toHaveLength(off.length)
  })

  it('内容链三段：内容、服务、端', () => {
    const { container } = render(<App />)
    expect(screen.getByRole('img', { name: /内容链路三段/ })).toBeInTheDocument()
    for (const t of ['内容', '服务', '端']) {
      expect(screen.getAllByText(t).length).toBeGreaterThan(0)
    }
    expect(container.querySelectorAll('.layer')).toHaveLength(3)
  })

  it('不写服务里没有的东西', () => {
    const { container } = render(<App />)
    const text = container.textContent ?? ''
    expect(text).not.toMatch(/救援方案|可读正文|交付/)
  })

  it('页脚列出五个平台组件与各自版本', () => {
    const { container } = render(<App />)
    expect(container.querySelectorAll('.parts li')).toHaveLength(versions.parts.length)
    for (const p of versions.parts) {
      expect(screen.getByRole('link', { name: p.name })).toHaveAttribute('href', p.home)
      expect(screen.getByText(p.ver)).toBeInTheDocument()
    }
  })

  it('平台组件不占独立小节', () => {
    render(<App />)
    for (const t of ['各端做到哪了', '版本从哪出去', '现在有什么']) {
      expect(screen.queryByRole('heading', { level: 2, name: t })).toBeNull()
    }
  })
})

afterEach(cleanup)
