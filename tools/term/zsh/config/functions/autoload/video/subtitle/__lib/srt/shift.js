import { _ } from 'golgoth';

/**
 * Move every cue in time. A start before zero is clamped to zero. A cue that
 * ends before zero is dropped, and the remaining cues are renumbered.
 * @param {object[]} cues - Cues with index, start, end (milliseconds) and text
 * @param {number} delay - Milliseconds to add, negative to move earlier
 * @returns {object[]} New cues
 */
export function shift(cues, delay) {
  return _.chain(cues)
    .map((cue) => ({
      ...cue,
      start: Math.max(0, cue.start + delay),
      end: cue.end + delay,
    }))
    .filter((cue) => cue.end >= 0)
    .map((cue, position) => ({ ...cue, index: position + 1 }))
    .value();
}
