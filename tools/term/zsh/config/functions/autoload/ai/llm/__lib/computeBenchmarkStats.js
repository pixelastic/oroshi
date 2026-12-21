import { _ } from 'golgoth';
import { computeCost } from './computeCost.js';

export let __;

/**
 * Compute the measures of a Model from its benchmark runs
 * @param {object[]} runs - One per call: passed and total test counts, timedOut and truncated flags, and stats (inputTokens, outputTokens, tokensPerSecond) or null
 * @param {object} [price] - Catalog price of the Model, with its perMillionTokens in dollars
 * @returns {{quality: number, speed: number|null, cost: number|null, failure: string|undefined}} Pass rate from 0 to 1, median tokens per second and mean cost per response. A Model with no usable answer also has the failure
 */
export function computeBenchmarkStats(runs, price) {
  // A Model that spends all its tokens before it answers is a hard fail
  if (_.some(runs, 'truncated')) {
    return {
      quality: 0,
      speed: null,
      cost: null,
      failure: 'reply cut off at the token limit',
    };
  }

  const answered = _.reject(runs, 'timedOut');
  const total = _.sumBy(runs, 'total');
  const passed = _.sumBy(answered, 'passed');
  const quality = total === 0 ? 0 : _.round(passed / total, 3);

  if (!_.isEmpty(runs) && _.isEmpty(answered)) {
    return {
      quality: 0,
      speed: null,
      cost: null,
      failure: 'every call timed out',
    };
  }

  const speeds = _.chain(answered)
    .map('stats.tokensPerSecond')
    .filter(_.isFinite)
    .value();
  const costs = _.chain(answered)
    .map(({ stats }) => computeCost({ ...stats, price }))
    .filter(_.isFinite)
    .value();

  return {
    quality,
    speed: __.median(speeds),
    // Rounded to drop float noise, a response costs fractions of a cent
    cost: _.isEmpty(costs) ? null : _.chain(costs).mean().round(8).value(),
  };
}

__ = {
  /**
   * Find the median of a list of numbers
   * @param {number[]} values - Numbers to rate
   * @returns {number|null} The median, null for an empty list
   */
  median(values) {
    if (_.isEmpty(values)) {
      return null;
    }
    const sorted = _.sortBy(values);
    const middle = Math.floor(sorted.length / 2);
    return sorted.length % 2 === 1
      ? sorted[middle]
      : (sorted[middle - 1] + sorted[middle]) / 2;
  },
};
