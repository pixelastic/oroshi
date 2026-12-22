import { register } from '../register.js';

describe('code-syntax', () => {
  const native = { type: 'native' };
  const next = vi.fn();
  const read = vi.fn();
  const resolve = vi.fn();
  const $ = { plugin: { root: '/mod' }, fs: { read }, ui: { resolve } };
  const files = {
    'code-syntax.jsonc': '// Table\n{ "keyword": "Keyword" }',
    'neovim-syntax.json': '{"default":{"Keyword":{"color":"kw","bold":true}}}',
    'colors.json': '{"kw":{"hex":"#111111"}}',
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

  beforeEach(() => {
    vi.stubGlobal('h', (type, props, ...children) => ({
      type,
      props,
      children,
    }));
    hooks = {};
    register((name, ...args) => {
      hooks[name] = args.at(-1);
    });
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
