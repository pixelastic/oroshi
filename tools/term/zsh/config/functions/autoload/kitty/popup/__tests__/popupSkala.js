import { __, popupSkala } from '../__lib/popupSkala.js';

describe('popupSkala', () => {
  beforeEach(() => {
    vi.spyOn(__, 'run').mockReturnValue({});
    vi.spyOn(__, 'popupPrompt');
    vi.spyOn(__, 'popupScreenHelper').mockReturnValue([]);
    vi.spyOn(__, 'popupError').mockReturnValue();
  });

  it('adds the typed command to the allowlist', async () => {
    __.popupPrompt.mockReturnValue('ls -la');

    const actual = await popupSkala();

    expect(actual).toEqual(true);
    expect(__.run).toHaveBeenCalledWith([
      'bin-zsh',
      'skills-allowlist-add',
      'ls -la',
    ]);
  });

  it('prefills the prompt with the first command found on screen', async () => {
    __.popupScreenHelper.mockReturnValue(['git-pullrequest-read', 'jq']);
    __.popupPrompt.mockReturnValue('git-pullrequest-read');

    await popupSkala();

    expect(__.popupPrompt).toHaveBeenCalledWith('Add to allowlist:', {
      initial: 'git-pullrequest-read',
    });
  });

  it('uses the helper lookup started by the caller', async () => {
    __.popupPrompt.mockReturnValue('');

    await popupSkala({ helper: Promise.resolve(['jq']) });

    expect(__.popupScreenHelper).not.toHaveBeenCalled();
    expect(__.popupPrompt).toHaveBeenCalledWith('Add to allowlist:', {
      initial: 'jq',
    });
  });

  it('opens an empty prompt when nothing is found on screen', async () => {
    __.popupPrompt.mockReturnValue('');

    await popupSkala();

    expect(__.popupPrompt).toHaveBeenCalledWith('Add to allowlist:', {
      initial: '',
    });
  });

  it.each([
    { title: 'cancelled', input: null },
    { title: 'empty', input: '' },
  ])('adds nothing when $title', async ({ input }) => {
    __.popupPrompt.mockReturnValue(input);

    const actual = await popupSkala();

    expect(actual).toEqual(false);
    expect(__.run).not.toHaveBeenCalled();
  });

  it('keeps the error visible when the add fails', async () => {
    __.popupPrompt.mockReturnValue('ls -la');
    __.run.mockImplementation(() => {
      throw new Error('failed');
    });

    const actual = await popupSkala();

    expect(actual).toEqual(false);
    expect(__.popupError).toHaveBeenCalledWith(
      'Could not add to allowlist: ls -la',
    );
  });
});
