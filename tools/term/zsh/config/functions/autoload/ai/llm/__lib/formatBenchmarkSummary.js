import { _ } from 'golgoth';

/**
 * Format the measures of a benchmarked Model as one line
 * @param {string} path - Full path of the Model
 * @param {object} measures - Measures, as computed by computeBenchmarkStats
 * @param {number} measures.quality - Pass rate, from 0 to 1
 * @param {number|null} measures.speed - Median tokens per second
 * @param {number|null} measures.cost - Mean cost per response in dollars
 * @param {string} [measures.failure] - Why the Model has no usable answer
 * @returns {string} The line
 */
export function formatBenchmarkSummary(
  path,
  { quality, speed, cost, failure },
) {
  return _.chain([
    path,
    `${Math.round(quality * 1000) / 10}% passed`,
    `${speed === null ? 'n/a' : Math.round(speed)} tok/s`,
    cost === null ? 'n/a' : `$${cost.toFixed(4)}`,
    failure,
  ])
    .compact()
    .join(' · ')
    .value();
}
