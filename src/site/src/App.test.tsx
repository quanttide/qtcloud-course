import { describe, it, expect, afterEach } from 'vitest'
import { render, screen, cleanup } from '@testing-library/react'
import '@testing-library/jest-dom/vitest'
import App from './App'
import versions from './data/versions.json'
import content from './data/content.json'

describe('课程云官网', () => {
  it('四个小节，顺序是数字、内容链、进度、发布', () => {
    render(<App />)
    expect(screen.getByRole('heading', { level: 1, name: /量潮课程云/ })).toBeInTheDocument()
    const h2s = screen.getAllByRole('heading', { level: 2 }).map((el) => el.textContent)
    expect(h2s).toEqual(['现在有什么', '内容怎么走', '各端做到哪了', '版本从哪出去'])
  })

  it('主行动只有一个：进去看课', () => {
    render(<App />)
    const links = screen.getAllByRole('link')
    const primary = links.filter((a) => a.className === 'primary')
    expect(primary).toHaveLength(1)
    expect(primary[0]).toHaveAttribute('href', 'https://lite.course.cloud.quanttide.com/')
  })

  it('数字取自 content.json', () => {
    const { container } = render(<App />)
    expect(container.querySelectorAll('.figure')).toHaveLength(content.figures.length)
    for (const f of content.figures) {
      expect(screen.getByText(String(f.value))).toBeInTheDocument()
    }
  })

  it('内容链四段都在', () => {
    const { container } = render(<App />)
    expect(screen.getByRole('img', { name: /内容链路四段/ })).toBeInTheDocument()
    for (const t of ['内容', '服务', '端', '交付']) {
      expect(screen.getAllByText(t).length).toBeGreaterThan(0)
    }
    expect(container.querySelectorAll('.layer')).toHaveLength(4)
  })

  it('进度图：五个组件，段数按 stage 累计', () => {
    const { container } = render(<App />)
    expect(screen.getByRole('img', { name: new RegExp(`站点版本 v${versions.product}`) })).toBeInTheDocument()
    expect(container.querySelectorAll('.row')).toHaveLength(versions.parts.length)
    const expected = versions.parts.reduce((n, p) => n + p.stage, 0)
    expect(container.querySelectorAll('.seg.on')).toHaveLength(expected)
  })

  it('发布图：四站与未定的两端', () => {
    const { container } = render(<App />)
    expect(screen.getByRole('img', { name: /发布顺序：第 0 站/ })).toBeInTheDocument()
    for (const t of ['GitHub Release', '课程站点', '学员站', '内容管线', 'Windows', 'Mac']) {
      expect(screen.getAllByText(t).length).toBeGreaterThan(0)
    }
    expect(container.querySelectorAll('.st')).toHaveLength(6)
  })
})

afterEach(cleanup)
