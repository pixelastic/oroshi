import { _ } from 'golgoth';

export let __;

/**
 * Build rectangular Values, with their Current range and Max range
 * @param {object} options - Rows as read from the API
 * @param {string[][]} options.rows - Rows of the Tab. The API omits trailing empty cells, so rows can differ in width
 * @param {number} [options.limit] - Row limit. Only the first rows are kept. All the rows are kept when omitted
 * @param {object} [options.start] - First cell of the rows, as { column, row } starting at 1. It is A1 when omitted
 * @param {object} [options.size] - Size asked for, as { width, height }. A side that is undefined comes from the rows
 * @returns {object} { values, currentRange, maxRange, isTruncated }, ranges in A1 notation without the name of the Tab
 */
export function buildValues({
  rows,
  limit = Infinity,
  start = { column: 1, row: 1 },
  size = {},
}) {
  if (_.isEmpty(rows) && !(size.width && size.height)) {
    return {
      values: [],
      currentRange: '',
      maxRange: '',
      isTruncated: false,
    };
  }

  // The width comes from all the rows, so a dropped row still counts
  const width = size.width ?? _.chain(rows).map('length').max().value();
  const rowCount = size.height ?? rows.length;
  const keptRows = _.times(Math.min(rowCount, limit), (index) =>
    _.get(rows, index, []),
  );
  const values = _.map(keptRows, (row) =>
    _.times(width, (index) => _.get(row, index, '')),
  );
  const firstCell = `${__.columnLetters(start.column)}${start.row}`;
  const lastColumn = __.columnLetters(start.column + width - 1);

  return {
    values,
    currentRange: `${firstCell}:${lastColumn}${__.lastRow(start.row, keptRows.length)}`,
    maxRange: `${firstCell}:${lastColumn}${__.lastRow(start.row, rowCount)}`,
    isTruncated: keptRows.length < rowCount,
  };
}

__ = {
  /**
   * Give the number of the last row of a block
   * @param {number} firstRow - Number of the first row, starting at 1
   * @param {number} rowCount - Number of rows in the block
   * @returns {number} Number of the last row
   */
  lastRow(firstRow, rowCount) {
    return firstRow + rowCount - 1;
  },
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
