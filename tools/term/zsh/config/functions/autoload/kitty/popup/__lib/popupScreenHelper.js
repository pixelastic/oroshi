import { execFile } from 'node:child_process';
import { promisify } from 'node:util';

export let __;

const LAST_LINES_COUNT = 15;
const execFileAsync = promisify(execFile);

/**
 * Find the helper Claude Code asks to confirm, on the screen below the overlay
 * The dialog must be displayed at the bottom of the screen, as:
 *   ❌ <helper> ❌
 *   ...
 *   Do you want to proceed?
 * Only uses node builtins, so it can start before firost is loaded
 * @returns {Promise<string|null>} The helper name, or null if none is found
 */
export async function popupScreenHelper() {
  try {
    const { stdout: windowId } = await __.run([
      'bin-zsh',
      'kitty-overlay-window-id',
    ]);
    const { stdout: screen } = await __.run([
      'bin-zsh',
      'kitty-window-text',
      windowId.trim(),
    ]);

    return __.parseHelper(screen);
  } catch {
    // Not an overlay, or the window cannot be read
    return null;
  }
}

__ = {
  /**
   * Run a command and return its output
   * @param {string[]} command - Command and its arguments
   * @returns {Promise<{stdout: string}>} What the command printed
   */
  async run([file, ...args]) {
    const { stdout } = await execFileAsync(file, args);
    return { stdout };
  },
  /**
   * Extract the helper of the last confirmation dialog of a screen
   * @param {string} screen - Text of the window
   * @returns {string|null} The helper name, or null if no pending dialog
   */
  parseHelper(screen) {
    const lines = screen.split('\n').slice(-LAST_LINES_COUNT);
    const helperIndex = lines.findLastIndex((line) => /❌ .+ ❌/.test(line));
    if (helperIndex === -1) {
      return null;
    }

    // The dialog is already answered if the question is gone
    const isPending = lines
      .slice(helperIndex)
      .some((line) => line.includes('Do you want to proceed?'));
    if (!isPending) {
      return null;
    }

    return lines[helperIndex].match(/❌ (.+) ❌/)[1].trim();
  },
};
