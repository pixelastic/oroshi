import { _ } from 'golgoth';

export let __;

/**
 * Build rectangular Values, with their Current range and Max range
 * @param {object} options - Rows as read from the API
 * @param {string[][]} options.rows - Rows of the Tab. The API omits trailing empty cells, so rows can differ in width
 * @param {number} [options.limit] - Row limit. Only the first rows are kept. All the rows are kept when omitted
 * @returns {object} { values, currentRange, maxRange, isTruncated }, ranges in A1 notation without the name of the Tab
 */
export function buildValues({ rows, limit = Infinity }) {
  if (_.isEmpty(rows)) {
    return {
      values: [],
      currentRange: '',
      maxRange: '',
      isTruncated: false,
    };
  }

  // The width comes from all the rows, so a dropped row still counts
  const width = _.chain(rows).map('length').max().value();
  const keptRows = _.take(rows, limit);
  const values = _.map(keptRows, (row) =>
    _.times(width, (index) => _.get(row, index, '')),
  );
  const lastColumn = __.columnLetters(width);

  return {
    values,
    currentRange: `A1:${lastColumn}${keptRows.length}`,
    maxRange: `A1:${lastColumn}${rows.length}`,
    isTruncated: keptRows.length < rows.length,
  };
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
