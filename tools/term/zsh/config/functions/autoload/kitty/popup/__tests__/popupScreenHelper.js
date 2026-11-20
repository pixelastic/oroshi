import { __, popupScreenHelper } from '../__lib/popupScreenHelper.js';

describe('popupScreenHelper', () => {
  let currentScreen = '';
  beforeEach(() => {
    vi.spyOn(__, 'run');
    __.run.mockImplementation(([, helper]) => {
      if (helper === 'kitty-overlay-window-id') {
        return { stdout: '11' };
      }
      return { stdout: currentScreen };
    });
  });

  const dialog = [
    '│ git-pullrequest-read 231 | jq .title',
    '',
    'Hook PreToolUse:Bash requires confirmation for this command:',
    '❌ git-pullrequest-read ❌',
    '',
    'Do you want to proceed?',
    '❯ 1. Yes',
    '  2. No',
  ].join('\n');

  it.each([
    {
      title: 'the helper of a dialog',
      screen: dialog,
      expected: 'git-pullrequest-read',
    },
    {
      title: 'the last helper when several dialogs are visible',
      screen: `❌ old-helper ❌\nDo you want to proceed?\n${dialog}`,
      expected: 'git-pullrequest-read',
    },
    {
      title: 'nothing when no dialog is displayed',
      screen: 'just some output\n$ ',
      expected: null,
    },
    {
      title: 'nothing when the dialog is already answered',
      screen: '❌ git-pullrequest-read ❌\nsome later output',
      expected: null,
    },
    {
      title: 'nothing when the dialog is out of the last 15 lines',
      screen: `${dialog}\n${'x\n'.repeat(15)}`,
      expected: null,
    },
  ])('returns $title', async ({ screen, expected }) => {
    currentScreen = screen;

    const actual = await popupScreenHelper();

    expect(actual).toEqual(expected);
  });

  it('reads the text of the window below the overlay', async () => {
    currentScreen = dialog;

    await popupScreenHelper();

    expect(__.run).toHaveBeenCalledWith(
      ['bin-zsh', 'kitty-window-text', '11'],
      { stdout: false, stderr: false },
    );
  });

  it('returns null when the window cannot be found', async () => {
    __.run.mockImplementation(() => {
      throw new Error('Not an overlay window');
    });

    const actual = await popupScreenHelper();

    expect(actual).toEqual(null);
  });
});
