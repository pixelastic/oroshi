import { _ } from 'golgoth';
import { computeCost } from './computeCost.js';

export let __;

/**
 * Compute the measures of a Model from its benchmark runs
 * @param {object[]} runs - One per call: problem, passed and total test counts, timedOut and truncated flags, and stats (inputTokens, outputTokens, durationMs) or null. A cut-off call has stats, and counts in quality, cost and speed
 * @param {object} [price] - Catalog price of the Model, with its perMillionTokens in dollars
 * @returns {{quality: number, reliability: number, speed: number|null, cost: number|null, failure: string|undefined}} Pass rate and reliability (share of calls that ran to the end, neither cut off nor timed out) from 0 to 1, and the duration in seconds and the cost in dollars of one pass of the suite. A Model with no usable answer also has the failure
 */
export function computeBenchmarkStats(runs, price) {
  const answered = _.reject(runs, 'timedOut');
  const total = _.sumBy(runs, 'total');
  const passed = _.sumBy(answered, 'passed');
  const quality = total === 0 ? 0 : _.round(passed / total, 3);
  const completed = _.reject(runs, (run) => run.timedOut || run.truncated);
  const reliability = _.isEmpty(runs)
    ? 0
    : _.round(completed.length / runs.length, 3);

  if (!_.isEmpty(runs) && _.isEmpty(answered)) {
    return {
      quality: 0,
      reliability,
      speed: null,
      cost: null,
      failure: 'every call timed out',
    };
  }

  return {
    quality,
    reliability,
    // Rounded to drop float noise
    speed: __.sumOfMeans(
      answered,
      ({ stats }) =>
        _.isFinite(stats?.durationMs) ? stats.durationMs / 1000 : null,
      3,
    ),
    cost: __.sumOfMeans(
      answered,
      ({ stats }) => computeCost({ ...stats, price }),
      8,
    ),
  };
}

__ = {
  /**
   * Sum, over the problems, the mean of a value over the attempts of each problem
   * @param {object[]} runs - Runs that answered
   * @param {Function} getValue - Gives the value of a run, anything but a finite number is skipped
   * @param {number} precision - Decimals kept in the sum
   * @returns {number|null} The sum, null when no run has a value
   */
  sumOfMeans(runs, getValue, precision) {
    const means = _.chain(runs)
      .groupBy('problem')
      .map((attempts) =>
        _.chain(attempts).map(getValue).filter(_.isFinite).mean().value(),
      )
      .filter(_.isFinite)
      .value();
    return _.isEmpty(means)
      ? null
      : _.chain(means).sum().round(precision).value();
  },
};
