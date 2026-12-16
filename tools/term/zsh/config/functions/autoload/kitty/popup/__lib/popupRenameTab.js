import { run } from 'firost';
import { popupPrompt } from './popupPrompt.js';
import { renameTabTitle } from './renameTabTitle.js';

export let __;

const MARKER = '▮';

/**
 * Ask for a new display name for the active tab, and set it through Kitty remote control
 * The metadata of the title (kind and identity) is kept
 * Nothing changes if the user cancels or leaves the name empty
 * @returns {Promise<boolean>} True if the title was set
 */
export async function popupRenameTab() {
  const current = await __.getTabTitle();
  const initial = current.split(MARKER)[0];

  const answer = await __.popupPrompt('Rename tab:', { initial });

  // Cancelled or nothing typed
  if (!answer) {
    return false;
  }

  await __.setTabTitle(renameTabTitle(current, answer));
  return true;
}

__ = {
  /**
   * Read the full title of the tab that holds the popup
   * @returns {Promise<string>} Full title of the tab
   */
  async getTabTitle() {
    const { stdout } = await __.run(['bin-zsh', 'kitty-tab-title'], {
      stdout: false,
    });
    return stdout.trim();
  },
  /**
   * Set the full title of the tab that holds the popup
   * @param {string} title - New full title
   */
  async setTabTitle(title) {
    await __.run(['bin-zsh', 'kitty-remote', 'set-tab-title', title]);
  },
  run,
  popupPrompt,
};
