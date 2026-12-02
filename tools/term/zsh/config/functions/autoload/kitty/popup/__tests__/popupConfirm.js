import { __, popupConfirm } from '../__lib/popupConfirm.js';

describe('popupConfirm', () => {
  beforeEach(() => {
    vi.spyOn(__, 'run').mockReturnValue({ stdout: '11\n' });
  });

  it('sends Enter to the parent window of the overlay', async () => {
    await popupConfirm();

    expect(__).toHaveProperty('run.mock.calls', [
      [['bin-zsh', 'kitty-overlay-window-id'], { stdout: false }],
      [['bin-zsh', 'kitty-window-send-text', '11', '\\r'], { stdout: false }],
    ]);
  });

  it('sends nothing when the window is not an overlay', async () => {
    __.run.mockImplementation(() => {
      throw new Error('Not an overlay window');
    });

    await popupConfirm();

    expect(__.run).toHaveBeenCalledTimes(1);
  });
});
