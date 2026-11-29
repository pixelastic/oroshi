import { _ } from 'golgoth';

export let __;

const TIMING = /^(\d+):(\d{2}):(\d{2})[,.](\d{1,3})$/;

/**
 * Parse the content of an SRT file
 * @param {string} content - Raw file content, with any BOM or line endings
 * @returns {object[]} One cue per block: index, start and end (milliseconds)
 * and text
 */
export function parse(content) {
  const normalized = content.replace(/^﻿/, '').replaceAll('\r\n', '\n');

  return _.chain(normalized)
    .split(/\n{2,}/)
    .map(_.trim)
    .compact()
    .map((block) => __.parseBlock(block))
    .value();
}

__ = {
  /**
   * @param {string} block - One cue: index, timing line, then text lines
   * @returns {object} The cue
   */
  parseBlock(block) {
    const [index, timing, ...text] = block.split('\n');
    const [start, end] = timing.split(' --> ');

    return {
      index: Number.parseInt(index, 10),
      start: __.parseTimestamp(start),
      end: __.parseTimestamp(end),
      text: text.join('\n'),
    };
  },
  /**
   * @param {string} timestamp - Like 00:01:02,003
   * @returns {number} Milliseconds
   */
  parseTimestamp(timestamp) {
    const match = TIMING.exec(timestamp.trim());
    if (!match) {
      throw new Error(`Invalid SRT timestamp: ${timestamp}`);
    }
    const [hours, minutes, seconds] = match.slice(1, 4).map(Number);
    const milliseconds = Number(match[4].padEnd(3, '0'));

    return ((hours * 60 + minutes) * 60 + seconds) * 1000 + milliseconds;
  },
};
