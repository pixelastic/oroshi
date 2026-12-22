import { register } from '../register.js';

describe('subagent-status', () => {
  const next = vi.fn();
  const invalidate = vi.fn();
  const list = vi.fn();
  const get = vi.fn();
  const read = vi.fn();
  const $ = {
    ui: { invalidate },
    agent: { list },
    env: { get },
    fs: { read },
  };
  const files = {
    '/oroshi/tools/term/zsh/config/theming/dist/icons.json': {
      claude: { spinoff: { subagent: 'ICON ' } },
    },
    '/oroshi/tools/term/zsh/config/theming/dist/colors.json': {
      'claude-spinoff-subagent-pending': { ansi: 1 },
      'claude-spinoff-subagent-review-code': { ansi: 2 },
      'claude-spinoff-subagent-review-spec': { ansi: 3 },
      'claude-spinoff-subagent-running': { ansi: 4 },
    },
  };
  const statusLine = { props: { text: 'A\u00a0\u2042', isWorking: true } };
  let hooks;

  /**
   * Raise an event through the hook of the mod
   * @param {string} name - Event name
   * @param {object} event - Event input
   * @returns {Promise<object>} Answer of the hook
   */
  const raise = async (name, event) => await hooks[name]($, event, next);

  beforeEach(() => {
    hooks = {};
    register((name, ...args) => {
      const component = args.length > 1 ? args[0].component : null;
      hooks[component ? `${name}:${component}` : name] = args.at(-1);
    });
    next.mockReturnValue('answer');
    list.mockReturnValue([{ status: 'running', description: 'Fetch docs' }]);
    get.mockReturnValue('/oroshi');
    read.mockImplementation((filepath) => JSON.stringify(files[filepath]));
  });

  it.each([
    { name: 'agent.spawn', input: { description: 'Fetch docs' } },
    { name: 'turn.start', input: { agentId: 'a1' } },
    { name: 'turn.complete', input: { agentId: 'a1' } },
  ])('redraws the status bar on a subagent $name', async ({ name, input }) => {
    const actual = await raise(name, input);

    expect(actual).toEqual('answer');
    expect(next).toHaveBeenCalledWith(input);
    expect(invalidate).toHaveBeenCalledWith('ui.render');
  });

  it.each(['turn.start', 'turn.complete'])(
    'does not redraw it on a main %s',
    async (name) => {
      await raise(name, { turnId: 't1' });

      expect(invalidate).not.toHaveBeenCalled();
    },
  );

  it.each(['running', 'idle', 'completed'])(
    'passes a %s agent row on as hidden, with its other props unchanged',
    async (status) => {
      const props = { id: 'a1', status, isHidden: false, rowIds: ['a1'] };

      const actual = await raise('ui.render:AgentRow', { props });

      expect(actual).toEqual('answer');
      expect(next).toHaveBeenCalledWith({
        props: { ...props, isHidden: true },
      });
    },
  );

  it('draws the live agents with the theme', async () => {
    await raise('ui.render:StatusLine', statusLine);

    expect(next).toHaveBeenCalledWith({
      props: { text: 'A\u00a0\x1b[38;5;4mICON \x1b[39m', isWorking: true },
    });
  });

  it('passes a null text on unchanged', async () => {
    const event = { props: { text: null } };

    await raise('ui.render:StatusLine', event);

    expect(next).toHaveBeenCalledWith(event);
    expect(list).not.toHaveBeenCalled();
  });

  it('reads the theme files only once', async () => {
    await raise('ui.render:StatusLine', statusLine);
    await raise('ui.render:StatusLine', statusLine);

    expect(read).toHaveBeenCalledTimes(2);
  });
});
