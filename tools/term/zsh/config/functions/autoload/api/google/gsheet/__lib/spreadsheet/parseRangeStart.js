import { _ } from 'golgoth';

/**
 * Find the first cell of a Range
 * @param {string} range - Range in A1 notation: a block, a cell, a row or a column
 * @returns {object} { column, row }, both starting at 1. A row starts at the column A, and a column starts at the row 1
 */
export function parseRangeStart(range) {
  const [, letters, digits] = range
    .replaceAll('$', '')
    .toUpperCase()
    .match(/^([A-Z]*)(\d*)/);

  // A is 1, Z is 26, AA is 27
  const column = _.reduce(
    letters,
    (total, letter) => total * 26 + letter.charCodeAt(0) - 64,
    0,
  );

  return {
    column: column || 1,
    row: Number(digits) || 1,
  };
}
