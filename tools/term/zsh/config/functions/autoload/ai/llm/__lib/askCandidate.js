import { _ } from 'golgoth';
import { promptWithRetries } from './promptWithRetries.js';

export let __;

/**
 * Ask a Model for the commit message of a fixture
 * Any failure, even a rate limit that does not go away, gives null, so the
 * fixture counts as a loss and the others go on
 * @param {object} options - Options
 * @param {string} options.path - Full path of the Model, like groq/openai/gpt-oss-120b
 * @param {string} options.input - Input of the fixture, sent as it is
 * @param {number} options.timeoutMs - Time after which the call counts as failed
 * @returns {Promise<string|null>} The commit message, or null when the call failed, timed out or answered nothing
 */
export async function askCandidate({ path, input, timeoutMs }) {
  try {
    const call = await __.promptWithRetries({
      path,
      prompt: input,
      timeoutMs,
    });
    return _.trim(call.answer) || null;
  } catch {
    return null;
  }
}

__ = {
  promptWithRetries,
};
