import { describe, it, expect, afterEach } from 'vitest'
import { render, screen, cleanup } from '@testing-library/react'
import '@testing-library/jest-dom/vitest'
import App from './App'
import versions from './data/versions.json'

describe('课程云官网', () => {
  it('两节正文：一门课、内容怎么走', () => {
    render(<App />)
    expect(screen.getByRole('heading', { level: 1, name: /量潮课程云/ })).toBeInTheDocument()
    const h2s = screen.getAllByRole('heading', { level: 2 }).map((el) => el.textContent)
    expect(h2s).toEqual(['一门课', '内容怎么走'])
  })

  it('主行动只有一个：进去看课', () => {
    render(<App />)
    const primary = screen.getAllByRole('link').filter((a) => a.className === 'primary')
    expect(primary).toHaveLength(1)
    expect(primary[0]).toHaveAttribute('href', 'https://lite.course.cloud.quanttide.com/')
  })

  it('结构图：课程里三个课时，课时里是场景格子', () => {
    const { container } = render(<App />)
    expect(screen.getByRole('img', { name: /一门课由课时组成/ })).toBeInTheDocument()
    expect(container.querySelectorAll('.course')).toHaveLength(1)
    expect(container.querySelectorAll('.lesson')).toHaveLength(3)
    expect(container.querySelectorAll('.scene')).toHaveLength(9)
    expect(screen.getByText('验收标准')).toBeInTheDocument()
  })

  it('宣传站不列具体课程', () => {
    const { container } = render(<App />)
    const text = container.textContent ?? ''
    for (const name of ['生产实习', '氛围编程', '知识工作', '大数据导论', '氛围创作', '软件工程']) {
      expect(text).not.toContain(name)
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
    expect(text).not.toMatch(/救援方案|可读正文|交付|14 门|36 课时/)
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
