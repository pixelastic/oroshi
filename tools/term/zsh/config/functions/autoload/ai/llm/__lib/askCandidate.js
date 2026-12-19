import { _ } from 'golgoth';
import { sleep } from 'firost';
import { promptModel } from './promptModel.js';

export let __;

// A rate limit gets a call, then up to 3 retries, after 1, 2 and 4 seconds
const MAX_RETRIES = 3;
const FIRST_WAIT_MS = 1000;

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
    const call = await __.promptWithRetries({ path, input, timeoutMs });
    return _.trim(call.answer) || null;
  } catch {
    return null;
  }
}

__ = {
  /**
   * Send the input to the Model, and retry when the provider rate limits it
   * @param {object} options - Options
   * @param {string} options.path - Full path of the Model
   * @param {string} options.input - Input of the fixture, sent as it is
   * @param {number} options.timeoutMs - Time after which the call counts as failed
   * @param {number} [retry] - Number of retries already made
   * @returns {Promise<object>} The reply of promptModel
   */
  async promptWithRetries({ path, input, timeoutMs }, retry = 0) {
    try {
      return await __.promptModel({ path, prompt: input, timeoutMs });
    } catch (error) {
      const isRateLimit = /rate limit/i.test(error.message);
      if (!isRateLimit || retry >= MAX_RETRIES) {
        throw error;
      }
      await __.sleep(FIRST_WAIT_MS * 2 ** retry);
      return await __.promptWithRetries({ path, input, timeoutMs }, retry + 1);
    }
  },
  promptModel,
  sleep,
};
