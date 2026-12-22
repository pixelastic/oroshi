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

test('an Edit result draws our diff in place of the native one', async ($, on) => {
  on('fs.read', (_, e) => ({ value: FILES[e.path.split('/').at(-1) ?? ''] }))
  // Stands for the native result
  on('ui.render', { component: 'ToolResult' }, ($, e) => {
    const { Text } = $.ui.resolve(e)
    return Text({ children: 'native diff' })
  })

  const ui = await $.ui.mount({
    plugin: 'code-syntax',
    surface: 'terminal',
    component: 'ToolResult',
    props: {
      tool_use_id: 'toolu_1',
      tool: 'Edit',
      isErrored: false,
      output: {
        filePath: '/repo/Dockerfile',
        structuredPatch: [
          { oldStart: 1, oldLines: 0, newStart: 1, newLines: 1, lines: ['+FROM node'] },
        ],
      },
    },
  })

  expect(await ui.findAll({ type: 'Text', text: /^native diff$/ })).toHaveLength(0)
  expect(await ui.findAll({ type: 'Text', text: /^FROM$/ })).toHaveLength(1)
  await ui.unmount()
})

test('a created file is cut after 10 lines', async ($, on) => {
  on('fs.read', (_, e) => ({ value: FILES[e.path.split('/').at(-1) ?? ''] }))

  const ui = await $.ui.mount({
    plugin: 'code-syntax',
    surface: 'terminal',
    component: 'ToolResult',
    props: {
      tool_use_id: 'toolu_2',
      tool: 'Write',
      isErrored: false,
      output: {
        type: 'create',
        filePath: '/repo/Dockerfile',
        content: 'FROM node\n'.repeat(12),
        structuredPatch: [],
        originalFile: null,
      },
    },
  })

  expect(await ui.findAll({ type: 'Text', text: /^FROM$/ })).toHaveLength(10)
  expect(await ui.find({ type: 'Text', text: /^… \+2 lines$/ })).toBeDefined()
  await ui.unmount()
})
