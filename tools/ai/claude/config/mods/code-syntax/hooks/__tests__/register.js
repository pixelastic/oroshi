import { __, register } from '../register.js';

describe('code-syntax', () => {
  const native = { type: 'native' };
  const next = vi.fn();
  const read = vi.fn();
  const resolve = vi.fn();
  const $ = { plugin: { root: '/mod' }, fs: { read }, ui: { resolve } };
  const files = {
    'code-syntax.jsonc': '// Table\n{ "keyword": "Keyword" }',
    'neovim-syntax.json': '{"default":{"Keyword":{"color":"kw","bold":true}}}',
    'colors.json':
      '{"kw":{"hex":"#111111"},"green-7":{"hex":"#00ff00"},"red-8":{"hex":"#ff0000"}}',
  };
  let hooks;

  /**
   * Draw a code block through the hook of the mod
   * @param {object} [props] - Props of the block
   * @param {string} [surface] - Surface drawing the block
   * @returns {Promise<object>} Tree drawn
   */
  const draw = async (props = {}, surface = 'terminal') => {
    const event = {
      component: 'CodeBlock',
      surface,
      props: { language: 'js', source: 'const a', isClosed: true, ...props },
    };
    return await hooks['ui.render']($, event, next);
  };

  /**
   * Draw a tool result through the hook of the mod
   * @param {object} [props] - Props of the result
   * @param {string} [surface] - Surface drawing the result
   * @returns {Promise<object>} Tree drawn
   */
  const drawTool = async (props = {}, surface = 'terminal') => {
    const event = {
      component: 'ToolResult',
      surface,
      props: {
        tool_use_id: 'toolu_1',
        tool: 'Edit',
        isErrored: false,
        output: {
          filePath: '/repo/main.js',
          structuredPatch: [
            { oldStart: 9, newStart: 9, lines: [' a', '-b', '+const'] },
          ],
        },
        ...props,
      },
    };
    return await hooks['ui.render']($, event, next);
  };

  /**
   * Draw the result of a Write that created a file
   * @param {number} count - Number of lines of the file
   * @param {object} [props] - Props of the result
   * @returns {Promise<Array>} Rows drawn, as text
   */
  const drawCreated = async (count, props = {}) => {
    const lines = Array.from({ length: count }, (_, i) => `line${i + 1}\n`);
    const output = {
      type: 'create',
      filePath: '/repo/file.nope',
      content: lines.join(''),
      structuredPatch: [],
    };
    const tree = await drawTool({ tool: 'Write', output, ...props });
    const getText = (node) =>
      typeof node === 'string' ? node : node.children.map(getText).join('');
    return tree.children.map(getText);
  };

  beforeEach(() => {
    next.mockClear();
    read.mockClear();
    vi.stubGlobal('h', (type, props, ...children) => ({
      type,
      props,
      children,
    }));
    hooks = {};
    // Both drawing hooks share one event name: route on the component
    const drawers = {};
    register((name, ...args) => {
      if (name === 'ui.render') {
        drawers[args[0].component] = args.at(-1);
        return;
      }
      hooks[name] = args.at(-1);
    });
    hooks['ui.render'] = ($$, e, nextHook) =>
      drawers[e.component]($$, e, nextHook);
    next.mockReturnValue(native);
    resolve.mockReturnValue({ Box: 'Box', Text: 'Text' });
    read.mockImplementation((path) => files[path.split('/').at(-1)]);
  });

  afterEach(() => {
    vi.unstubAllGlobals();
  });

  it('draws one row per line, with the styles of the palette', async () => {
    const actual = await draw({ source: 'const a\n\nb' });

    const text = (props, ...children) => ({ type: 'Text', props, children });
    expect(actual).toEqual({
      type: 'Box',
      props: { flexDirection: 'column' },
      children: [
        text({}, text({ color: '#111111', bold: true }, 'const'), ' a'),
        text({}, ' '),
        text({}, 'b'),
      ],
    });
  });

  it.each([
    { title: 'unknown language', props: { language: 'nope' } },
    { title: 'empty language', props: { language: '' } },
    { title: 'unclosed block', props: { isClosed: false, source: '' } },
    { title: 'other surface', surface: 'desktop' },
  ])('keeps the native display: $title', async ({ props, surface }) => {
    const actual = await draw(props, surface);

    expect(actual).toBe(native);
  });

  it('keeps the native display when drawing fails', async () => {
    read.mockImplementation(() => {
      throw new Error('missing file');
    });

    const actual = await draw();

    expect(actual).toBe(native);
  });

  it('draws the rows of a diff in place of the native result', async () => {
    const actual = await drawTool();

    const element = (type, props, ...children) => ({ type, props, children });
    const row = (background, gutter, ...spans) =>
      element(
        'Box',
        background,
        element(
          'Box',
          { flexShrink: 0 },
          element('Text', gutter[0], gutter[1]),
        ),
        element('Text', {}, ...spans),
      );
    expect(actual).toEqual(
      element(
        'Box',
        { flexDirection: 'column', paddingLeft: 2 },
        row({}, [{}, ' 9   '], 'a'),
        row(
          { backgroundColor: 'diffRemoved' },
          [{ color: '#ff0000' }, '10 - '],
          'b',
        ),
        row(
          { backgroundColor: 'diffAdded' },
          [{ color: '#00ff00' }, '10 + '],
          element('Text', { color: '#111111', bold: true }, 'const'),
        ),
      ),
    );
    expect(next).not.toHaveBeenCalled();
  });

  it('draws a short created file whole and numbered', async () => {
    const actual = await drawCreated(2);

    expect(actual).toEqual(['1   line1', '2   line2']);
  });

  it.each([
    { input: 11, expected: '… +1 line' },
    { input: 25, expected: '… +15 lines' },
  ])('cuts a created file of $input lines', async ({ input, expected }) => {
    const actual = await drawCreated(input);

    expect(actual).toHaveLength(11);
    expect(actual.slice(-2)).toEqual(['10   line10', expected]);
  });

  it('draws a created file whole in the expanded view', async () => {
    await drawCreated(25);

    const actual = await drawCreated(25, { isExpanded: true });

    expect(actual).toHaveLength(25);
  });

  it('highlights a patch once', async () => {
    vi.spyOn(__, 'drawDiff');

    const first = await drawTool();
    const second = await drawTool();

    expect(second).toEqual(first);
    // The same rows object is drawn again: they were not rebuilt
    const [[, firstRows], [, secondRows]] = __.drawDiff.mock.calls;
    expect(secondRows).toBe(firstRows);
  });

  it.each([
    { title: 'errored call', props: { isErrored: true } },
    { title: 'other tool', props: { tool: 'Read' } },
    { title: 'running call', props: { output: undefined } },
    { title: 'unreadable output', props: { output: 'Nope' } },
    {
      title: 'created empty file',
      props: {
        tool: 'Write',
        output: { type: 'create', content: '', structuredPatch: [] },
      },
    },
    { title: 'other surface', surface: 'desktop' },
  ])('keeps the native row: $title', async ({ props, surface }) => {
    const actual = await drawTool(props, surface);

    expect(actual).toBe(native);
    expect(next).toHaveBeenCalledTimes(1);
  });

  it('keeps the native row when drawing fails', async () => {
    resolve.mockImplementation(() => {
      throw new Error('no elements');
    });

    const actual = await drawTool();

    expect(actual).toBe(native);
  });

  it('reads the data files once', async () => {
    await hooks['session.start']($, {}, next);
    await draw();
    await draw({ source: 'let b' });

    expect(read).toHaveProperty('mock.calls', [
      ['/mod/code-syntax.jsonc'],
      ['/mod/../../../../../term/zsh/config/theming/dist/neovim-syntax.json'],
      ['/mod/../../../../../term/zsh/config/theming/dist/colors.json'],
    ]);
  });
});
