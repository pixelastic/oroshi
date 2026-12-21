import Bottleneck from 'bottleneck';
import { promptModel } from './promptModel.js';

export let __;

// A rate limit gets a call, then up to 5 retries
const MAX_RETRIES = 5;
// Wait when the provider does not say how long to wait: 1, 2, 4... seconds
const FIRST_WAIT_MS = 1000;
// Added to the wait of the provider, as its figure is rounded
const MARGIN_MS = 500;
const WAIT_PATTERN = /try again in ([\d.]+)(ms|s)\b/i;

/**
 * Send a prompt to a Model, and retry when the provider rate limits it
 * The wait happens outside promptModel, so it never counts in the stats of the call
 * @param {object} options - Options
 * @param {string} options.path - Full path of the Model, like groq/openai/gpt-oss-120b
 * @param {string} options.prompt - Prompt to send
 * @param {number} options.timeoutMs - Time after which the call counts as failed
 * @returns {Promise<object>} The reply of promptModel
 */
export async function promptWithRetries({ path, prompt, timeoutMs }) {
  return await __.getLimiter(path).schedule(() =>
    __.promptModel({ path, prompt, timeoutMs }),
  );
}

__ = {
  // One limiter per Model, as providers set their limits per Model
  limiters: new Map(),
  /**
   * Get the limiter of a Model, and create it on first use
   * @param {string} path - Full path of the Model
   * @returns {Bottleneck} The limiter, that retries the calls the provider rate limits
   */
  getLimiter(path) {
    if (!__.limiters.has(path)) {
      const limiter = new Bottleneck();
      limiter.on('failed', (error, { retryCount }) =>
        __.retryDelay(error, retryCount),
      );
      __.limiters.set(path, limiter);
    }
    return __.limiters.get(path);
  },
  /**
   * Tell how long to wait before retrying a failed call
   * @param {Error} error - Error of the call
   * @param {number} retryCount - Number of retries already made
   * @returns {number|undefined} Wait in milliseconds, or undefined to give up
   */
  retryDelay(error, retryCount) {
    if (!/rate limit/i.test(error.message) || retryCount >= MAX_RETRIES) {
      return undefined;
    }
    const match = error.message.match(WAIT_PATTERN);
    if (!match) {
      return FIRST_WAIT_MS * 2 ** retryCount;
    }
    const [, amount, unit] = match;
    const waitMs = unit === 's' ? Number(amount) * 1000 : Number(amount);
    return Math.ceil(waitMs) + MARGIN_MS;
  },
  promptModel,
};
