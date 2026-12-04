import { run } from 'firost';
import { popupPrompt } from './popupPrompt.js';

export let __;

/**
 * Ask for a request and start a detached `claude -p "/sidequest <request>"` call
 * The call outlives the popup and runs in the current directory
 * Nothing is started if the user cancels or leaves the request empty
 * @returns {Promise<boolean>} True if the call was started
 */
export async function popupSidequest() {
  const request = await __.popupPrompt('Sidequest:');

  // Cancelled or nothing to ask
  if (!request) {
    return false;
  }

  // Do not wait: the call must outlive the popup
  void __.run(
    [
      'claude',
      '-p',
      `/sidequest ${request}`,
      '--model',
      'claude-sonnet-5-5',
      '--effort',
      'low',
      '--no-session-persistence',
      '--allowedTools',
      'Bash(sidequest:*)',
    ],
    { detached: true },
  );
  return true;
}

__ = {
  run,
  popupPrompt,
};
