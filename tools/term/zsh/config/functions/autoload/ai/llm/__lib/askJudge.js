import { _ } from 'golgoth';
import { sleep } from 'firost';
import { promptModel } from './promptModel.js';

export let __;

const JUDGE_PATH = 'anthropic/claude-opus-5-5';
// Opus can think for a while, but a verdict is one letter
const JUDGE_TIMEOUT_MS = 5 * 60 * 1000;
// A rate limit gets a call, then up to 3 retries, after 1, 2 and 4 seconds
const MAX_RETRIES = 3;
const FIRST_WAIT_MS = 1000;

/**
 * Ask the judge which of two commit messages is better for a diff
 * The judge sees the two messages as A and B, and nothing else about them
 * @param {object} options - Options
 * @param {string} options.diff - The input of the commit workflow, with the diff
 * @param {string} options.first - Commit message shown as A
 * @param {string} options.second - Commit message shown as B
 * @returns {Promise<{pick: string|null, cost: number}>} The letter the judge picked, or null when the answer is not exactly A or B, and the cost of the call in dollars
 */
export async function askJudge({ diff, first, second }) {
  const prompt = __.buildPrompt({ diff, first, second });
  const call = await __.promptWithRetries(prompt);
  return {
    pick: __.parsePick(call.answer),
    cost: call.stats?.cost ?? 0,
  };
}

__ = {
  /**
   * Build the prompt of the judge
   * @param {object} options - Options
   * @param {string} options.diff - The input of the commit workflow, with the diff
   * @param {string} options.first - Commit message shown as A
   * @param {string} options.second - Commit message shown as B
   * @returns {string} The prompt
   */
  buildPrompt({ diff, first, second }) {
    return [
      'You judge two commit messages written for the same change.',
      'Decide which message is better. A message is better when it is:',
      '- accurate to the diff: it says what the diff does, and nothing else',
      '- clear: a reader understands the change from the message alone',
      '- well formed as a Conventional Commit: type(scope): subject, then an optional body',
      '',
      'The change:',
      '',
      diff,
      '',
      `Message A:\n${first}`,
      '',
      `Message B:\n${second}`,
      '',
      'Answer with only the letter A or B.',
    ].join('\n');
  },
  /**
   * Send the prompt to the judge, and retry when the provider rate limits it
   * @param {string} prompt - The prompt of the judge
   * @param {number} [retry] - Number of retries already made
   * @returns {Promise<object>} The reply of promptModel
   */
  async promptWithRetries(prompt, retry = 0) {
    try {
      return await __.promptModel({
        path: JUDGE_PATH,
        prompt,
        timeoutMs: JUDGE_TIMEOUT_MS,
      });
    } catch (error) {
      const isRateLimit = /rate limit/i.test(error.message);
      if (!isRateLimit || retry >= MAX_RETRIES) {
        throw error;
      }
      await __.sleep(FIRST_WAIT_MS * 2 ** retry);
      return await __.promptWithRetries(prompt, retry + 1);
    }
  },
  /**
   * Read the verdict of the judge, strictly
   * @param {string} answer - Raw answer of the judge
   * @returns {string|null} A or B, or null when the answer is anything else
   */
  parsePick(answer) {
    const trimmed = _.trim(answer);
    return trimmed === 'A' || trimmed === 'B' ? trimmed : null;
  },
  promptModel,
  sleep,
};
