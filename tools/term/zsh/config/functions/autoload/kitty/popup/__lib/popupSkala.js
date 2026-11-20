import { run } from 'firost';
import { popupError } from './popupError.js';
import { popupPrompt } from './popupPrompt.js';
import { popupScreenHelper } from './popupScreenHelper.js';

export let __;

/**
 * Ask for one command, prefilled with the helper Claude Code asks to confirm and add it to the Claude Code skills allowlist
 * Nothing is added if the user cancels or leaves the answer empty
 * @param {object} [options] - Options
 * @param {Promise<string|null>} [options.helper] - Helper lookup already started by the caller, so it runs while this module loads
 * @returns {Promise<boolean>} True if the command was added, false otherwise
 */
export async function popupSkala(options = {}) {
  const helper = options.helper ?? __.popupScreenHelper();
  const initial = (await helper) ?? '';
  const command = await __.popupPrompt('Add to allowlist:', { initial });

  // Cancelled or nothing to add
  if (!command) {
    return false;
  }

  try {
    await __.run(['bin-zsh', 'skills-allowlist-add', command]);
    return true;
  } catch {
    await __.popupError(`Could not add to allowlist: ${command}`);
    return false;
  }
}

__ = {
  run,
  popupError,
  popupPrompt,
  popupScreenHelper,
};
