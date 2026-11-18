import { _ } from 'golgoth';

/**
 * Find the size a Range asks for
 * @param {string} range - Range in A1 notation: a block, a cell, a row or a column
 * @returns {object} { width, height } in cells. A side is undefined when the Range leaves it open, such as the rows of B:B
 */
export function parseRangeSize(range) {
  const [first, last = first] = range
    .replaceAll('$', '')
    .toUpperCase()
    .split(':')
    .map((corner) => {
      const [, letters, digits] = corner.match(/^([A-Z]*)(\d*)/);
      // A is 1, Z is 26, AA is 27
      const column = _.reduce(
        letters,
        (total, letter) => total * 26 + letter.charCodeAt(0) - 64,
        0,
      );
      return { column, row: Number(digits) };
    });

  return {
    width:
      first.column && last.column ? last.column - first.column + 1 : undefined,
    height: first.row && last.row ? last.row - first.row + 1 : undefined,
  };
}
