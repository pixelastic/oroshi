import { _ } from 'golgoth';
import { exists, read } from 'firost';
import { parse } from './srt/index.js';

export let __;

// Scales tried when fitting: none, 23.976 fps to 25 fps and the reverse
const SCALES = [1, 25 / 23.976, 23.976 / 25];
// Width of the histogram bins used to find the coarse offset
const BIN_SECONDS = 0.5;
// Largest offset looked for, in either direction
const MAX_OFFSET_SECONDS = 150;
// Two cues match when their start times are this close
const TOLERANCE_SECONDS = 1.5;
// Below this many cues, no verdict can be trusted
const MIN_CUES = 20;
// At least this ratio of matching cues means aligned
const ALIGNED_RATIO = 0.8;
// Under this ratio of matching cues means misaligned
const MISALIGNED_RATIO = 0.6;

/**
 * Tell whether a candidate SRT file has the same cue timings as a reference.
 * Cross-correlates the start times to find a coarse offset, then fits a scale
 * and an offset such that reference ~ candidate * scale + offset.
 * @param {string} candidatePath - SRT file to check
 * @param {string} referencePath - SRT file to compare against
 * @returns {Promise<object>} Verdict: level (aligned, misaligned or unsure),
 * ratio of cues of the shorter file matching as they are, fitted scale and fitted offset
 * (seconds)
 * @throws {Error} When a file does not exist
 */
export async function checkAlignment(candidatePath, referencePath) {
  const candidate = await __.readStarts(candidatePath);
  const reference = await __.readStarts(referencePath);

  const ratio = __.coverage(candidate, reference, { scale: 1, offset: 0 });
  const fit = __.fit(candidate, reference);
  const fitRatio = __.coverage(candidate, reference, fit);
  const count = Math.min(candidate.length, reference.length);

  return {
    level: __.level({ ratio, fitRatio, count }),
    ratio: _.round(ratio, 3),
    scale: _.round(fit.scale, 5),
    offset: _.round(fit.offset, 2),
  };
}

__ = {
  /**
   * @param {string} filepath - Path to an SRT file
   * @returns {Promise<number[]>} Sorted cue start times, in seconds
   * @throws {Error} When the file does not exist
   */
  async readStarts(filepath) {
    if (!(await exists(filepath))) {
      throw new Error(`Cannot find ${filepath}`);
    }

    return _.chain(parse(await read(filepath)))
      .map((cue) => cue.start / 1000)
      .sortBy()
      .value();
  },
  /**
   * @param {number[]} sorted - Sorted numbers
   * @param {number} value - Value to look for
   * @returns {number} Signed distance to the nearest number, Infinity if empty
   */
  nearestDiff(sorted, value) {
    const index = _.sortedIndex(sorted, value);
    return _.chain([sorted[index - 1], sorted[index]])
      .reject(_.isUndefined)
      .map((other) => other - value)
      .minBy(Math.abs)
      .defaultTo(Number.POSITIVE_INFINITY)
      .value();
  },
  /**
   * @param {number[]} candidate - Candidate start times
   * @param {number[]} reference - Sorted reference start times
   * @param {object} transform - Scale and offset applied to the candidate
   * @param {number} transform.scale - Multiplier of the candidate times
   * @param {number} transform.offset - Seconds added after scaling
   * @returns {number[]} Signed distance of each candidate cue to the nearest
   * reference cue, for the cues within tolerance
   */
  residuals(candidate, reference, { scale, offset }) {
    return _.chain(candidate)
      .map((start) => __.nearestDiff(reference, start * scale + offset))
      .filter((diff) => Math.abs(diff) <= TOLERANCE_SECONDS)
      .value();
  },
  /**
   * @param {number[]} candidate - Candidate start times
   * @param {number[]} reference - Sorted reference start times
   * @param {object} transform - Scale and offset applied to the candidate
   * @returns {number} Ratio of candidate cues matching a reference cue
   */
  matchRatio(candidate, reference, transform) {
    if (_.isEmpty(candidate)) {
      return 0;
    }
    return (
      __.residuals(candidate, reference, transform).length / candidate.length
    );
  },
  /**
   * Cues missing from the longer file do not count against the shorter one, so
   * the ratio is taken from the side that matches best
   * @param {number[]} candidate - Candidate start times
   * @param {number[]} reference - Sorted reference start times
   * @param {object} transform - Scale and offset applied to the candidate
   * @param {number} transform.scale - Multiplier of the candidate times
   * @param {number} transform.offset - Seconds added after scaling
   * @returns {number} Highest ratio of cues matching, in either direction
   */
  coverage(candidate, reference, { scale, offset }) {
    const inverse = { scale: 1 / scale, offset: -offset / scale };
    return Math.max(
      __.matchRatio(candidate, reference, { scale, offset }),
      __.matchRatio(reference, candidate, inverse),
    );
  },
  /**
   * @param {number[]} values - Numbers
   * @returns {number} The median, 0 if empty
   */
  median(values) {
    return _.sortBy(values)[Math.floor(values.length / 2)] ?? 0;
  },
  /**
   * Histogram of the offsets between every candidate and nearby reference cue
   * @param {number[]} candidate - Candidate start times
   * @param {number[]} reference - Sorted reference start times
   * @param {number} scale - Scale applied to the candidate
   * @returns {object} Coarse offset (seconds) and how much its peak stands out
   * of the histogram (z-score)
   */
  findPeak(candidate, reference, scale) {
    const counts = _.chain(candidate)
      .flatMap((start) => {
        const scaled = start * scale;
        const low = _.sortedIndex(reference, scaled - MAX_OFFSET_SECONDS);
        const high = _.sortedLastIndex(reference, scaled + MAX_OFFSET_SECONDS);
        return _.map(reference.slice(low, high), (other) => other - scaled);
      })
      .countBy((diff) => Math.floor(diff / BIN_SECONDS))
      .value();

    const binCount = (2 * MAX_OFFSET_SECONDS) / BIN_SECONDS;
    const values = _.values(counts);
    const mean = _.sum(values) / binCount;
    const variance =
      _.sumBy(values, (value) => value ** 2) / binCount - mean ** 2;
    const [bin, peak] = _.chain(counts).toPairs().maxBy(1).value() ?? [0, 0];

    return {
      offset: (Number(bin) + 0.5) * BIN_SECONDS,
      zScore: variance > 0 ? (peak - mean) / Math.sqrt(variance) : 0,
    };
  },
  /**
   * @param {number[]} candidate - Candidate start times
   * @param {number[]} reference - Sorted reference start times
   * @returns {object} Scale and offset such that reference ~ candidate * scale +
   * offset
   */
  fit(candidate, reference) {
    const best = _.chain(SCALES)
      .map((scale) => ({
        scale,
        ...__.findPeak(candidate, reference, scale),
      }))
      .maxBy('zScore')
      .value();

    // Refine the coarse offset with the median of the remaining gaps
    const gaps = __.residuals(candidate, reference, best);
    return { scale: best.scale, offset: best.offset + __.median(gaps) };
  },
  /**
   * @param {object} stats - ratio and fitRatio (candidate cues matching before
   * and after the fit), and count (cues of the shortest file)
   * @param {number} stats.ratio - Ratio of matching cues before the fit
   * @param {number} stats.fitRatio - Ratio of matching cues after the fit
   * @param {number} stats.count - Cue count of the shortest file
   * @returns {string} aligned, misaligned or unsure
   */
  level({ ratio, fitRatio, count }) {
    if (count < MIN_CUES) {
      return 'unsure';
    }
    if (ratio >= ALIGNED_RATIO) {
      return 'aligned';
    }
    // A shifted file is confidently misaligned when the fit explains it
    if (ratio < MISALIGNED_RATIO || fitRatio >= ALIGNED_RATIO) {
      return 'misaligned';
    }
    return 'unsure';
  },
};
