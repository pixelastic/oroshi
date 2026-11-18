import { _ } from 'golgoth';

export let __;

/**
 * Build rectangular Values, with their Current range and Max range
 * @param {object} options - Rows as read from the API
 * @param {string[][]} options.rows - Rows of the Tab. The API omits trailing empty cells, so rows can differ in width
 * @returns {object} { values, currentRange, maxRange }, ranges in A1 notation without the name of the Tab
 */
export function buildValues({ rows }) {
  if (_.isEmpty(rows)) {
    return { values: [], currentRange: '', maxRange: '' };
  }

  const width = _.chain(rows).map('length').max().value();
  const values = _.map(rows, (row) =>
    _.times(width, (index) => _.get(row, index, '')),
  );
  const range = `A1:${__.columnLetters(width)}${rows.length}`;

  return { values, currentRange: range, maxRange: range };
}

__ = {
  /**
   * Convert a column number to its letters
   * @param {number} columnNumber - 1 is A, 26 is Z, 27 is AA
   * @returns {string} Letters of the column
   */
  columnLetters(columnNumber) {
    if (columnNumber <= 0) {
      return '';
    }
    const index = columnNumber - 1;
    const letter = String.fromCharCode(65 + (index % 26));
    return __.columnLetters(Math.floor(index / 26)) + letter;
  },
};
