import { register } from '../register.js';

describe('suggestion-down', () => {
  const next = vi.fn();
  const fill = vi.fn();
  const read = vi.fn();
  const $ = { prompt: { fill, read } };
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
      hooks[name] = args.at(-1);
    });
    next.mockReturnValue({ isShown: true });
    read.mockReturnValue({ text: '', cursor: 0 });
    fill.mockReturnValue({ isFilled: true });
  });

  it('fills the empty prompt with the suggestion on Down', async () => {
    await raise('prompt.suggest', { text: 'run the tests' });
    next.mockClear();

    const actual = await raise('ui.key', { key: 'down' });

    expect(actual).toEqual({});
    expect(fill).toHaveBeenCalledWith({ text: 'run the tests' });
    expect(next).not.toHaveBeenCalled();
  });

  it('accepts a suggestion only once', async () => {
    await raise('prompt.suggest', { text: 'run the tests' });
    await raise('ui.key', { key: 'down' });
    await raise('ui.key', { key: 'down' });

    expect(fill).toHaveBeenCalledTimes(1);
  });

  it('keeps the suggestion when a subagent turn starts', async () => {
    await raise('prompt.suggest', { text: 'run the tests' });
    await raise('turn.start', { agentId: 'a1' });
    await raise('ui.key', { key: 'down' });

    expect(fill).toHaveBeenCalledWith({ text: 'run the tests' });
  });

  describe('Down keeps its default behavior', () => {
    const down = { key: 'down' };

    it.each([
      { title: 'without a suggestion', key: down },
      {
        title: 'with a suggestion that is not shown',
        suggestion: { isShown: false },
        key: down,
      },
      {
        title: 'with a draft',
        suggestion: { isShown: true },
        draft: 'my draft',
        key: down,
      },
      {
        title: 'with Shift held',
        suggestion: { isShown: true },
        key: { key: 'down', shift: true },
      },
      {
        title: 'once a new turn started',
        suggestion: { isShown: true },
        isTurnStarted: true,
        key: down,
      },
    ])('$title', async ({ suggestion, draft = '', isTurnStarted, key }) => {
      read.mockReturnValue({ text: draft, cursor: draft.length });
      if (suggestion) {
        next.mockReturnValue(suggestion);
        await raise('prompt.suggest', { text: 'run the tests' });
      }
      if (isTurnStarted) {
        await raise('turn.start', { text: 'hello', turnId: 't1' });
      }
      next.mockClear();

      await raise('ui.key', key);

      expect(fill).not.toHaveBeenCalled();
      expect(next).toHaveBeenCalledWith(key);
    });

    it('when the prompt can not be filled', async () => {
      fill.mockReturnValue({ isFilled: false });
      await raise('prompt.suggest', { text: 'run the tests' });
      next.mockClear();

      await raise('ui.key', down);

      expect(next).toHaveBeenCalledWith(down);
    });
  });
});
