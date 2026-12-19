import { sleep } from 'firost';
import { promptModel } from './promptModel.js';

export let __;

// A rate limit gets a call, then up to 3 retries, after 1, 2 and 4 seconds
const MAX_RETRIES = 3;
const FIRST_WAIT_MS = 1000;

/**
 * Send a prompt to a Model, and retry when the provider rate limits it
 * @param {object} options - Options
 * @param {string} options.path - Full path of the Model, like groq/openai/gpt-oss-120b
 * @param {string} options.prompt - Prompt to send
 * @param {number} options.timeoutMs - Time after which the call counts as failed
 * @param {number} [retry] - Number of retries already made
 * @returns {Promise<object>} The reply of promptModel
 */
export async function promptWithRetries(
  { path, prompt, timeoutMs },
  retry = 0,
) {
  try {
    return await __.promptModel({ path, prompt, timeoutMs });
  } catch (error) {
    const isRateLimit = /rate limit/i.test(error.message);
    if (!isRateLimit || retry >= MAX_RETRIES) {
      throw error;
    }
    await __.sleep(FIRST_WAIT_MS * 2 ** retry);
    return await promptWithRetries({ path, prompt, timeoutMs }, retry + 1);
  }
}

__ = {
  promptModel,
  sleep,
};
