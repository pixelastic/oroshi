import { _ } from 'golgoth';

/**
 * Multiply every timestamp by a factor
 * @param {object[]} cues - Cues with index, start, end (milliseconds) and text
 * @param {number} factor - Multiplier, like 1.001
 * @returns {object[]} New cues
 */
export function scale(cues, factor) {
  return _.map(cues, (cue) => ({
    ...cue,
    start: Math.round(cue.start * factor),
    end: Math.round(cue.end * factor),
  }));
}
