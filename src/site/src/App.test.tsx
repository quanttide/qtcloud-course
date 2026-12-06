import { describe, it, expect, afterEach } from 'vitest'
import { render, screen, cleanup } from '@testing-library/react'
import '@testing-library/jest-dom/vitest'
import App from './App'

describe('课程云官网', () => {
  it('只有一节正文：一门课', () => {
    render(<App />)
    expect(screen.getByRole('heading', { level: 1, name: /量潮课程云/ })).toBeInTheDocument()
    const h2s = screen.getAllByRole('heading', { level: 2 }).map((el) => el.textContent)
    expect(h2s).toEqual(['一门课'])
  })

  it('主行动只有一个：进去看课', () => {
    render(<App />)
    const links = screen.getAllByRole('link')
    expect(links).toHaveLength(1)
    expect(links[0]).toHaveClass('primary')
    expect(links[0]).toHaveAttribute('href', 'https://lite.course.cloud.quanttide.com/')
  })

  it('结构图：课程里三个课时，课时里是场景格子', () => {
    const { container } = render(<App />)
    expect(screen.getByRole('img', { name: /一门课由课时组成/ })).toBeInTheDocument()
    expect(container.querySelectorAll('.course')).toHaveLength(1)
    expect(container.querySelectorAll('.lesson')).toHaveLength(3)
    expect(container.querySelectorAll('.scene')).toHaveLength(9)
    expect(screen.getByText('验收标准')).toBeInTheDocument()
  })

  it('宣传站不列具体课程、不摆平台组件', () => {
    const { container } = render(<App />)
    const text = container.textContent ?? ''
    for (const name of ['生产实习', '氛围编程', '知识工作', '内容服务', '内容管线', '课时工作台']) {
      expect(text).not.toContain(name)
    }
    expect(container.querySelector('footer')).toBeNull()
  })

  it('不写内部技术术语与数字', () => {
    const { container } = render(<App />)
    const text = container.textContent ?? ''
    expect(text).not.toMatch(/index\.md|API|OSS|救援方案|14 门/)
  })
})

afterEach(cleanup)
