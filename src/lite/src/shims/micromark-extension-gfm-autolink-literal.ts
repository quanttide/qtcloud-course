// micromark-extension-gfm-autolink-literal 的替身：只保留同名导出，返回空扩展。
// 真包（经 react-quanttide-course → remark-gfm 传入）的 GFM 自动链接规则里用了 lookbehind 正则，
// Safari 16.4 之前解析即抛 SyntaxError、整包不执行（白屏），构建守卫 forbidLookbehindRegex 卡这一条。
// 代价：裸 URL 不再自动变链接；其它 GFM 能力（表格、任务列表、脚注、删除线）不受影响。
export function gfmAutolinkLiteral() {
  return {}
}

export function gfmAutolinkLiteralHtml() {
  return {}
}
