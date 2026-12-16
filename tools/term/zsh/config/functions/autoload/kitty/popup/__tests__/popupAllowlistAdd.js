import { __, popupAllowlistAdd } from '../__lib/popupAllowlistAdd.js';

describe('popupAllowlistAdd', () => {
  beforeEach(() => {
    vi.spyOn(__, 'popupConfirm').mockReturnValue();
    vi.spyOn(__, 'run').mockReturnValue({});
    vi.spyOn(__, 'popupPrompt');
    vi.spyOn(__, 'popupScreenHelper').mockReturnValue([]);
    vi.spyOn(__, 'popupError').mockReturnValue();
  });

  it('adds each command in order when all are validated', async () => {
    __.popupScreenHelper.mockReturnValue(['git-read', 'jq', 'yarn-run']);
    __.popupPrompt.mockImplementation((_title, { initial }) => initial);

    const actual = await popupAllowlistAdd();

    expect(actual).toEqual(true);
    expect(__.popupPrompt).toHaveBeenCalledTimes(3);
    expect(__).toHaveProperty('run.mock.calls', [
      [['bin-zsh', 'allowlist-add', 'git-read']],
      [['bin-zsh', 'allowlist-add', 'jq']],
      [['bin-zsh', 'allowlist-add', 'yarn-run']],
    ]);
  });

  it('prefills each prompt with its own command', async () => {
    __.popupScreenHelper.mockReturnValue(['git-read', 'jq']);
    __.popupPrompt.mockReturnValue('');

    await popupAllowlistAdd();

    expect(__).toHaveProperty('popupPrompt.mock.calls', [
      ['Add to allowlist:', { initial: 'git-read' }],
      ['Add to allowlist:', { initial: 'jq' }],
    ]);
  });

  it('uses the helper lookup started by the caller', async () => {
    __.popupPrompt.mockReturnValue('');

    await popupAllowlistAdd({ helper: Promise.resolve(['jq']) });

    expect(__.popupScreenHelper).not.toHaveBeenCalled();
    expect(__.popupPrompt).toHaveBeenCalledWith('Add to allowlist:', {
      initial: 'jq',
    });
  });

  it.each([
    { title: 'Ctrl-C', input: null },
    { title: 'an empty answer', input: '' },
  ])('skips a command on $title and continues', async ({ input }) => {
    __.popupScreenHelper.mockReturnValue(['git-read', 'jq']);
    __.popupPrompt.mockReturnValueOnce(input).mockReturnValueOnce('jq');

    const actual = await popupAllowlistAdd();

    expect(actual).toEqual(false);
    expect(__.popupPrompt).toHaveBeenCalledTimes(2);
    expect(__).toHaveProperty('run.mock.calls', [
      [['bin-zsh', 'allowlist-add', 'jq']],
    ]);
  });

  it('skips a command whose add fails, shows the error and continues', async () => {
    __.popupScreenHelper.mockReturnValue(['git-read', 'jq']);
    __.popupPrompt.mockImplementation((_title, { initial }) => initial);
    __.run.mockImplementationOnce(() => {
      throw new Error('failed');
    });

    const actual = await popupAllowlistAdd();

    expect(actual).toEqual(false);
    expect(__.popupError).toHaveBeenCalledWith(
      'Could not add to allowlist: git-read',
    );
    expect(__.run).toHaveBeenLastCalledWith(['bin-zsh', 'allowlist-add', 'jq']);
  });

  it('adds a command typed by hand when none is found on screen', async () => {
    __.popupPrompt.mockReturnValue('ls -la');

    const actual = await popupAllowlistAdd();

    expect(actual).toEqual(true);
    expect(__.popupPrompt).toHaveBeenCalledTimes(1);
    expect(__.popupPrompt).toHaveBeenCalledWith('Add to allowlist:', {
      initial: '',
    });
    expect(__.run).toHaveBeenCalledWith(['bin-zsh', 'allowlist-add', 'ls -la']);
  });

  describe('confirmation', () => {
    it('sends Enter when every detected command is validated', async () => {
      __.popupScreenHelper.mockReturnValue(['git-read', 'jq']);
      __.popupPrompt.mockImplementation((_title, { initial }) => initial);

      await popupAllowlistAdd();

      expect(__.popupConfirm).toHaveBeenCalledTimes(1);
    });

    it('sends Enter once, after the last command', async () => {
      __.popupScreenHelper.mockReturnValue(['git-read', 'jq']);
      __.popupPrompt.mockImplementation((_title, { initial }) => initial);

      await popupAllowlistAdd();

      const lastRunOrder = __.run.mock.invocationCallOrder.at(-1);
      const confirmOrder = __.popupConfirm.mock.invocationCallOrder[0];
      expect(confirmOrder).toBeGreaterThan(lastRunOrder);
    });

    it('sends nothing when a command was skipped', async () => {
      __.popupScreenHelper.mockReturnValue(['git-read', 'jq']);
      __.popupPrompt.mockReturnValueOnce('').mockReturnValueOnce('jq');

      await popupAllowlistAdd();

      expect(__.popupConfirm).not.toHaveBeenCalled();
    });

    it('sends nothing when a command failed', async () => {
      __.popupScreenHelper.mockReturnValue(['git-read', 'jq']);
      __.popupPrompt.mockImplementation((_title, { initial }) => initial);
      __.run.mockImplementationOnce(() => {
        throw new Error('failed');
      });

      await popupAllowlistAdd();

      expect(__.popupConfirm).not.toHaveBeenCalled();
    });

    it('sends nothing when no dialog was detected, even if a command was typed', async () => {
      __.popupPrompt.mockReturnValue('ls -la');

      await popupAllowlistAdd();

      expect(__.popupConfirm).not.toHaveBeenCalled();
    });
  });

  it('adds nothing when the typed command is empty', async () => {
    __.popupPrompt.mockReturnValue('');

    const actual = await popupAllowlistAdd();

    expect(actual).toEqual(false);
    expect(__.run).not.toHaveBeenCalled();
  });
});
