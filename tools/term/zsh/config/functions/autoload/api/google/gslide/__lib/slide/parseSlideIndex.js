import { firostError } from 'firost';

/**
 * Check a 1-based Slide index against the number of positions of the Deck
 * @param {number|string} value - 1-based index, as a number or a string of the command line
 * @param {number} max - Highest valid index
 * @returns {number} The index, as a number. Throws GSLIDE_SLIDE_INDEX_OUT_OF_RANGE if it is not between 1 and max
 */
export function parseSlideIndex(value, max) {
  const index = Number(value);
  if (!Number.isInteger(index) || index < 1 || index > max) {
    throw firostError(
      'GSLIDE_SLIDE_INDEX_OUT_OF_RANGE',
      `The slideIndex ${value} is not between 1 and ${max}`,
    );
  }
  return index;
}
