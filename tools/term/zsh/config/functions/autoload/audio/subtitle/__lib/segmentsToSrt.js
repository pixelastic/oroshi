import { _ } from 'golgoth';
import { serialize } from './srt/index.js';

/**
 * Convert the segments of a Together verbose_json response to SRT content.
 * Text is trimmed, segments with empty text are skipped, and cues are
 * numbered from 1.
 * @param {object[]} segments - Segments with start and end (seconds) and text
 * @returns {string} SRT content, empty when there is no cue
 */
export function segmentsToSrt(segments) {
  const cues = _.chain(segments)
    .map((segment) => ({
      start: Math.round(segment.start * 1000),
      end: Math.round(segment.end * 1000),
      text: _.trim(segment.text),
    }))
    .filter('text')
    .map((cue, position) => ({ ...cue, index: position + 1 }))
    .value();

  return _.isEmpty(cues) ? '' : serialize(cues);
}
