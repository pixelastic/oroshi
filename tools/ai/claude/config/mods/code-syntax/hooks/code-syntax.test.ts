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

test('an Edit row draws our diff and empties the native one', async ($, on) => {
  on('fs.read', (_, e) => ({ value: FILES[e.path.split('/').at(-1) ?? ''] }))
  // Stands for the native row, which draws the patch it is given
  on('ui.render', { component: 'ToolUse' }, ($, e) => {
    const { Text } = $.ui.resolve(e)
    const { structuredPatch } = e.props.output as { structuredPatch: unknown[] }
    return Text({ children: `native hunks: ${structuredPatch.length}` })
  })

  const ui = await $.ui.mount({
    plugin: 'code-syntax',
    surface: 'terminal',
    component: 'ToolUse',
    props: {
      tool_use_id: 'toolu_1',
      tool: 'Edit',
      input: {},
      isRunning: false,
      isErrored: false,
      isInterrupted: false,
      output: {
        filePath: '/repo/Dockerfile',
        structuredPatch: [
          { oldStart: 1, oldLines: 0, newStart: 1, newLines: 1, lines: ['+FROM node'] },
        ],
      },
    },
  })

  expect(await ui.find({ type: 'Text', text: /^native hunks: 0$/ })).toBeDefined()
  expect(await ui.findAll({ type: 'Text', text: /^FROM$/ })).toHaveLength(1)
  await ui.unmount()
})
