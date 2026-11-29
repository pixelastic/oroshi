import { _ } from 'golgoth';

export let __;

/**
 * Write cues as the content of an SRT file
 * @param {object[]} cues - Cues with index, start, end (milliseconds) and text
 * @returns {string} SRT content, with LF line endings
 */
export function serialize(cues) {
  const blocks = _.map(cues, (cue) => {
    const timing = `${__.formatTimestamp(cue.start)} --> ${__.formatTimestamp(cue.end)}`;
    return [cue.index, timing, cue.text].join('\n');
  });

  return `${blocks.join('\n\n')}\n`;
}

__ = {
  /**
   * @param {number} milliseconds - Time since the start
   * @returns {string} Like 00:01:02,003
   */
  formatTimestamp(milliseconds) {
    const hours = Math.floor(milliseconds / 3600000);
    const minutes = Math.floor(milliseconds / 60000) % 60;
    const seconds = Math.floor(milliseconds / 1000) % 60;
    const rest = milliseconds % 1000;
    const [hoursText, minutesText, secondsText] = [hours, minutes, seconds].map(
      (value) => String(value).padStart(2, '0'),
    );

    return `${hoursText}:${minutesText}:${secondsText},${String(rest).padStart(3, '0')}`;
  },
};
