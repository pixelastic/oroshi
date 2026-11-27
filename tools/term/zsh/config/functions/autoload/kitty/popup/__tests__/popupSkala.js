import { __, popupSkala } from '../__lib/popupSkala.js';

describe('popupSkala', () => {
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

    const actual = await popupSkala();

    expect(actual).toEqual(true);
    expect(__.popupPrompt).toHaveBeenCalledTimes(3);
    expect(__).toHaveProperty('run.mock.calls', [
      [['bin-zsh', 'skills-allowlist-add', 'git-read']],
      [['bin-zsh', 'skills-allowlist-add', 'jq']],
      [['bin-zsh', 'skills-allowlist-add', 'yarn-run']],
    ]);
  });

  it('prefills each prompt with its own command', async () => {
    __.popupScreenHelper.mockReturnValue(['git-read', 'jq']);
    __.popupPrompt.mockReturnValue('');

    await popupSkala();

    expect(__).toHaveProperty('popupPrompt.mock.calls', [
      ['Add to allowlist:', { initial: 'git-read' }],
      ['Add to allowlist:', { initial: 'jq' }],
    ]);
  });

  it('uses the helper lookup started by the caller', async () => {
    __.popupPrompt.mockReturnValue('');

    await popupSkala({ helper: Promise.resolve(['jq']) });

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

    const actual = await popupSkala();

    expect(actual).toEqual(false);
    expect(__.popupPrompt).toHaveBeenCalledTimes(2);
    expect(__).toHaveProperty('run.mock.calls', [
      [['bin-zsh', 'skills-allowlist-add', 'jq']],
    ]);
  });

  it('skips a command whose add fails, shows the error and continues', async () => {
    __.popupScreenHelper.mockReturnValue(['git-read', 'jq']);
    __.popupPrompt.mockImplementation((_title, { initial }) => initial);
    __.run.mockImplementationOnce(() => {
      throw new Error('failed');
    });

    const actual = await popupSkala();

    expect(actual).toEqual(false);
    expect(__.popupError).toHaveBeenCalledWith(
      'Could not add to allowlist: git-read',
    );
    expect(__.run).toHaveBeenLastCalledWith([
      'bin-zsh',
      'skills-allowlist-add',
      'jq',
    ]);
  });

  it('adds a command typed by hand when none is found on screen', async () => {
    __.popupPrompt.mockReturnValue('ls -la');

    const actual = await popupSkala();

    expect(actual).toEqual(true);
    expect(__.popupPrompt).toHaveBeenCalledTimes(1);
    expect(__.popupPrompt).toHaveBeenCalledWith('Add to allowlist:', {
      initial: '',
    });
    expect(__.run).toHaveBeenCalledWith([
      'bin-zsh',
      'skills-allowlist-add',
      'ls -la',
    ]);
  });

  describe('confirmation', () => {
    it('sends Enter when every detected command is validated', async () => {
      __.popupScreenHelper.mockReturnValue(['git-read', 'jq']);
      __.popupPrompt.mockImplementation((_title, { initial }) => initial);

      await popupSkala();

      expect(__.popupConfirm).toHaveBeenCalledTimes(1);
    });

    it('sends Enter once, after the last command', async () => {
      __.popupScreenHelper.mockReturnValue(['git-read', 'jq']);
      __.popupPrompt.mockImplementation((_title, { initial }) => initial);

      await popupSkala();

      const lastRunOrder = __.run.mock.invocationCallOrder.at(-1);
      const confirmOrder = __.popupConfirm.mock.invocationCallOrder[0];
      expect(confirmOrder).toBeGreaterThan(lastRunOrder);
    });

    it('sends nothing when a command was skipped', async () => {
      __.popupScreenHelper.mockReturnValue(['git-read', 'jq']);
      __.popupPrompt.mockReturnValueOnce('').mockReturnValueOnce('jq');

      await popupSkala();

      expect(__.popupConfirm).not.toHaveBeenCalled();
    });

    it('sends nothing when a command failed', async () => {
      __.popupScreenHelper.mockReturnValue(['git-read', 'jq']);
      __.popupPrompt.mockImplementation((_title, { initial }) => initial);
      __.run.mockImplementationOnce(() => {
        throw new Error('failed');
      });

      await popupSkala();

      expect(__.popupConfirm).not.toHaveBeenCalled();
    });

    it('sends nothing when no dialog was detected, even if a command was typed', async () => {
      __.popupPrompt.mockReturnValue('ls -la');

      await popupSkala();

      expect(__.popupConfirm).not.toHaveBeenCalled();
    });
  });

  it('adds nothing when the typed command is empty', async () => {
    __.popupPrompt.mockReturnValue('');

    const actual = await popupSkala();

    expect(actual).toEqual(false);
    expect(__.run).not.toHaveBeenCalled();
  });
});
