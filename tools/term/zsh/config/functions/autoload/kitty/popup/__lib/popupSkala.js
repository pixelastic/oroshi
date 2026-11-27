import { _, pMap } from 'golgoth';
import { run } from 'firost';
import { popupError } from './popupError.js';
import { popupPrompt } from './popupPrompt.js';
import { popupScreenHelper } from './popupScreenHelper.js';

export let __;

/**
 * Ask once per helper Claude Code asks to confirm, prefilled with it, and add each answer to the Claude Code skills allowlist
 * A command is skipped if the user cancels, leaves the answer empty or the add fails
 * With no helper found, one empty prompt is shown
 * @param {object} [options] - Options
 * @param {Promise<string[]>} [options.helper] - Helpers lookup already started by the caller, so it runs while this module loads
 * @returns {Promise<boolean>} True if every command was added
 */
export async function popupSkala(options = {}) {
  const helpers = await (options.helper ?? __.popupScreenHelper());
  const initials = _.isEmpty(helpers) ? [''] : helpers;

  // Prompts must show one after the other
  const results = await pMap(initials, (initial) => __.promptAndAdd(initial), {
    concurrency: 1,
  });

  return _.every(results);
}

__ = {
  /**
   * Ask for one command and add it to the allowlist
   * @param {string} initial - Command prefilled in the prompt
   * @returns {Promise<boolean>} True if the command was added
   */
  async promptAndAdd(initial) {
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
  },
  run,
  popupError,
  popupPrompt,
  popupScreenHelper,
};
