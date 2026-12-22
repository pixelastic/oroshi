import { expect, test } from 'claude-code/testing'

const FILES: Record<string, string> = {
  'code-syntax.jsonc': '{ "keyword": "Keyword" }',
  'neovim-syntax.json': '{"default":{"Keyword":{"color":"kw","bold":true}}}',
  'colors.json': '{"kw":{"hex":"#111111"}}',
}

test('highlight.js loads inside the mod and colors a block', async ($, on) => {
  on('fs.read', (_, e) => ({ value: FILES[e.path.split('/').at(-1) ?? ''] }))

  const ui = await $.ui.mount({
    plugin: 'code-syntax',
    surface: 'terminal',
    component: 'CodeBlock',
    props: {
      language: 'dockerfile',
      source: 'FROM node\n\n\tRUN ls',
      isClosed: true,
    },
  })

  const keyword = await ui.find({ type: 'Text', text: /^FROM$/ })
  expect(keyword?.props).toMatchObject({ color: '#111111', bold: true })
  await ui.unmount()
})
