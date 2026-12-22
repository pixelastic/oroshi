import { _ } from 'golgoth';

export let __;

/**
 * Format the measures of a benchmarked Model as one line
 * @param {string} path - Full path of the Model
 * @param {object} measures - Measures, as computed by computeBenchmarkStats
 * @param {number} measures.quality - Pass rate, from 0 to 1
 * @param {number} measures.reliability - Share of calls that ran to the end, from 0 to 1
 * @param {number|null} measures.speed - Duration of one pass of the suite, in seconds
 * @param {number|null} measures.cost - Cost of one pass of the suite, in dollars
 * @param {string} [measures.failure] - Why the Model has no usable answer
 * @returns {string} The line
 */
export function formatBenchmarkSummary(
  path,
  { quality, reliability, speed, cost, failure },
) {
  return _.chain([
    path,
    `${Math.round(quality * 1000) / 10}% passed`,
    `${Math.round(reliability * 1000) / 10}% reliable`,
    speed === null ? 'n/a' : __.formatDuration(speed),
    cost === null ? 'n/a' : `$${cost.toFixed(4)}`,
    failure,
  ])
    .compact()
    .join(' · ')
    .value();
}

__ = {
  /**
   * Format a duration, in seconds below a minute and in minutes above
   * @param {number} seconds - Duration
   * @returns {string} Like 4.2s or 1m30s
   */
  formatDuration(seconds) {
    if (seconds < 60) {
      return `${seconds.toFixed(1)}s`;
    }
    const total = Math.round(seconds);
    return `${Math.floor(total / 60)}m${String(total % 60).padStart(2, '0')}s`;
  },
};
