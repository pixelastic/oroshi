import { run } from 'firost';

export let __;

/**
 * Send Enter to the parent window of the overlay, to confirm the Claude Code dialog
 * Does nothing if the window is not an overlay or cannot be written to
 * @returns {Promise<void>}
 */
export async function popupConfirm() {
  try {
    // Silence stdout, or firost prints the window ID on the terminal
    const { stdout: windowId } = await __.run(
      ['bin-zsh', 'kitty-overlay-window-id'],
      { stdout: false },
    );
    // kitty send-text turns the escaped \r into a real Enter
    await __.run(
      ['bin-zsh', 'kitty-window-send-text', windowId.trim(), '\\r'],
      {
        stdout: false,
      },
    );
  } catch {
    // Not an overlay, the dialog stays for the user to answer
  }
}

__ = {
  run,
};
