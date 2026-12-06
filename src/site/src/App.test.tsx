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

  it('课程册：一行一门课，格子数就是这门课的课时数', () => {
    const { container } = render(<App />)
    const rows = [...container.querySelectorAll('.grid li')]
    expect(rows).toHaveLength(courses.courses.length)
    rows.forEach((row, i) => {
      expect(row.querySelectorAll('.dot')).toHaveLength(courses.courses[i].lessons)
    })
    for (const c of courses.courses) {
      expect(screen.getByText(c.name)).toBeInTheDocument()
    }
  })

  it('格子只画有课时的，总格数等于课时总数', () => {
    const { container } = render(<App />)
    const total = courses.courses.reduce((n, c) => n + c.lessons, 0)
    expect(container.querySelectorAll('.grid .dot')).toHaveLength(total)
  })

  it('学员站有内容的课名可点，没有的不可点', () => {
    render(<App />)
    const on = courses.courses.filter((c) => c.liteLessons > 0)
    const off = courses.courses.filter((c) => c.liteLessons === 0)
    const links = screen.getAllByRole('link').filter((a) => a.className === 'nm on')
    expect(links).toHaveLength(on.length)
    expect(links[0]).toHaveAttribute('href', expect.stringContaining('lite.course.cloud.quanttide.com/courses/'))
    for (const c of off) {
      expect(screen.getByText(c.name).tagName).toBe('SPAN')
    }
  })

  it('内容链三个节点', () => {
    const { container } = render(<App />)
    expect(screen.getByRole('img', { name: /内容链路/ })).toBeInTheDocument()
    expect(container.querySelectorAll('.node')).toHaveLength(3)
  })

  it('不写服务里没有的东西', () => {
    const { container } = render(<App />)
    const text = container.textContent ?? ''
    expect(text).not.toMatch(/救援方案|可读正文|交付/)
  })

  it('页脚只有组件名，不挂版本号', () => {
    const { container } = render(<App />)
    const footLinks = container.querySelectorAll('.foot a')
    expect(footLinks).toHaveLength(versions.parts.length + 1)
    for (const p of versions.parts) {
      expect(screen.getByRole('link', { name: p.name })).toHaveAttribute('href', p.home)
    }
    expect(container.textContent).not.toMatch(/0\.1\.0-alpha\.1|0\.1\.0-beta/)
  })

  it('平台组件不占独立小节', () => {
    render(<App />)
    for (const t of ['各端做到哪了', '版本从哪出去', '现在有什么']) {
      expect(screen.queryByRole('heading', { level: 2, name: t })).toBeNull()
    }
  })
})

afterEach(cleanup)
