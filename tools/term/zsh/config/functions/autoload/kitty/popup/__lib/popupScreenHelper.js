import { _ } from 'golgoth';
import { run } from 'firost';

export let __;

const LAST_LINES_COUNT = 15;

/**
 * Find the helper Claude Code asks to confirm, on the screen below the overlay
 * The dialog must be displayed at the bottom of the screen, as:
 *   ❌ <helper> ❌
 *   ...
 *   Do you want to proceed?
 * @returns {Promise<string|null>} The helper name, or null if none is found
 */
export async function popupScreenHelper() {
  try {
    const options = { stdout: false, stderr: false };
    const { stdout: windowId } = await __.run(
      ['bin-zsh', 'kitty-overlay-window-id'],
      options,
    );
    const { stdout: screen } = await __.run(
      ['bin-zsh', 'kitty-window-text', windowId.trim()],
      options,
    );

    return __.parseHelper(screen);
  } catch {
    // Not an overlay, or the window cannot be read
    return null;
  }
}

__ = {
  /**
   * Extract the helper of the last confirmation dialog of a screen
   * @param {string} screen - Text of the window
   * @returns {string|null} The helper name, or null if no pending dialog
   */
  parseHelper(screen) {
    const lines = _.takeRight(screen.split('\n'), LAST_LINES_COUNT);
    const helperIndex = _.findLastIndex(lines, (line) => /❌ .+ ❌/.test(line));
    if (helperIndex === -1) {
      return null;
    }

    // The dialog is already answered if the question is gone
    const isPending = _.chain(lines)
      .drop(helperIndex)
      .some((line) => line.includes('Do you want to proceed?'))
      .value();
    if (!isPending) {
      return null;
    }

    return lines[helperIndex].match(/❌ (.+) ❌/)[1].trim();
  },
  run,
};
