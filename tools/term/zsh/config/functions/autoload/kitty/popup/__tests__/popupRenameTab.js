import { __, popupRenameTab } from '../__lib/popupRenameTab.js';

describe('popupRenameTab', () => {
  beforeEach(() => {
    vi.spyOn(__, 'getTabTitle').mockReturnValue('old▮worker:1/a');
    vi.spyOn(__, 'setTabTitle').mockReturnValue();
    vi.spyOn(__, 'popupPrompt');
  });

  it('prefills the prompt with the display name only', async () => {
    __.popupPrompt.mockReturnValue('new');

    await popupRenameTab();

    expect(__.popupPrompt).toHaveBeenCalledWith('Rename tab:', {
      initial: 'old',
    });
  });

  it('sets the new title with the metadata kept', async () => {
    __.popupPrompt.mockReturnValue('new');

    const actual = await popupRenameTab();

    expect(actual).toEqual(true);
    expect(__.setTabTitle).toHaveBeenCalledWith('new▮worker:1/a');
  });

  it.each([
    { title: 'cancelled', answer: null },
    { title: 'empty', answer: '' },
  ])('changes nothing when $title', async ({ answer }) => {
    __.popupPrompt.mockReturnValue(answer);

    const actual = await popupRenameTab();

    expect(actual).toEqual(false);
    expect(__.setTabTitle).not.toHaveBeenCalled();
  });
});

describe('popupRenameTab helpers', () => {
  beforeEach(() => {
    vi.spyOn(__, 'run');
  });

  it('reads the title from kitty-tab-title', async () => {
    __.run.mockReturnValue({ stdout: 'old▮worker:1/a\n' });

    const actual = await __.getTabTitle();

    expect(actual).toEqual('old▮worker:1/a');
    expect(__.run).toHaveBeenCalledWith(['bin-zsh', 'kitty-tab-title'], {
      stdout: false,
    });
  });

  it('sets the title through kitty-remote', async () => {
    __.run.mockReturnValue({});

    await __.setTabTitle('new▮worker:1/a');

    expect(__.run).toHaveBeenCalledWith([
      'bin-zsh',
      'kitty-remote',
      'set-tab-title',
      'new▮worker:1/a',
    ]);
  });
});
