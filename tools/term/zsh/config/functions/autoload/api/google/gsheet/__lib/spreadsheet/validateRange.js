import { firostError } from 'firost';

/**
 * Check that a Range does not hold a Tab name
 * @param {string} range - Range in A1 notation, such as B2:D5. Throws GSHEET_RANGE_INVALID if it contains a !
 */
export function validateRange(range) {
  // The Tab comes from --tabId or the URL, never from the Range
  if (range.includes('!')) {
    throw firostError(
      'GSHEET_RANGE_INVALID',
      `The Range "${range}" contains a "!". Pass the Range without the name of the Tab, and select the Tab with --tabId`,
    );
  }
}
