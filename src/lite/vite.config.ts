import { fileURLToPath } from 'node:url'
import { defineConfig } from 'vite'
import react from '@vitejs/plugin-react'

// 产物守卫：esbuild 不会帮你降级正则特性，而 Safari 16.4 之前遇到 lookbehind（`(?<=` / `(?<!`）
// 会直接抛 `SyntaxError: Invalid regular expression: invalid group specifier name`，
// 后果是整包不执行——手机上表现为白屏。这类正则只能从源头拿掉，所以卡在构建阶段。
function forbidLookbehindRegex() {
  return {
    name: 'forbid-lookbehind-regex',
    enforce: 'post' as const,
    generateBundle(_options: unknown, bundle: Record<string, unknown>) {
      for (const [file, output] of Object.entries(bundle)) {
        const code = (output as { code?: string }).code
        if (!code) {
          continue
        }
        const at = code.search(/\(\?<[=!]/)
        if (at === -1) {
          continue
        }
        const snippet = code.slice(Math.max(0, at - 60), at + 60).replace(/\s+/g, ' ')
        throw new Error(
          `${file} 含正则 lookbehind（(?<= / (?<!），iOS Safari 16.4 之前解析即抛 SyntaxError、整包不执行。` +
            `改写成「先吃掉一个前导字符 + 捕获组」的写法：…${snippet}…`,
        )
      }
    },
  }
}

// https://vite.dev/config/
export default defineConfig({
  plugins: [react(), forbidLookbehindRegex()],
  envPrefix: 'QTCLOUD_COURSE_',
  resolve: {
    alias: {
      // GFM 自动链接（裸 URL 变链接）的两个半边都用 lookbehind 正则，替身返回空扩展：
      // 裸 URL 不再自动变链接，其它 GFM 能力不动。真包不许改，所以从构建期换掉。
      'micromark-extension-gfm-autolink-literal': fileURLToPath(
        new URL('./src/shims/micromark-extension-gfm-autolink-literal.ts', import.meta.url),
      ),
      'mdast-util-gfm-autolink-literal': fileURLToPath(
        new URL('./src/shims/mdast-util-gfm-autolink-literal.ts', import.meta.url),
      ),
    },
  },
  build: {
    // 学员用手机打开：微信内置浏览器（X5 内核常见 Chromium 57–84）与老系统 WebView 解析不了
    // 默认 target（baseline-widely-available）留下的 `?.` / `??` / `||=` 等 ES2020+ 语法，
    // 连 ES2018/2019 的 `catch {}`、对象展开也在这批内核里缺席，整包不执行就是白屏。
    // 压到 es2017 让 esbuild 把这些语法降级掉。
    target: 'es2017',
  },
})
