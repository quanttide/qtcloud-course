// mdast-util-gfm-autolink-literal 的替身：只保留同名导出，返回空扩展。
// 真包（经 react-quanttide-course → remark-gfm 传入）在 mdast 阶段用四条 lookbehind 正则
// 把裸 URL / mailto: / xmpp: 变成链接——产物里的 `(?<!` 正是这四条，Safari 16.4 之前解析即抛
// SyntaxError、整包不执行（白屏），构建守卫 forbidLookbehindRegex 卡这一条。
// 代价：裸 URL 不再自动变链接；其它 GFM 能力（表格、任务列表、脚注、删除线）不受影响。
export function gfmAutolinkLiteralFromMarkdown() {
  return {}
}

export function gfmAutolinkLiteralToMarkdown() {
  return {}
}
