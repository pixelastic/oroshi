/**
 * Format one Spreadsheet, to give every command the same output
 * @param {object} input - The Spreadsheet, as read from the API
 * @param {string} input.spreadsheetId - Spreadsheet ID
 * @param {string} input.title - Title of the Spreadsheet
 * @param {number} input.tabId - Id of the Tab that was read
 * @param {object[]} input.tabs - Every Tab, as { tabId, title }
 * @param {string} input.currentRange - Range that the Values hold
 * @param {string} input.maxRange - Range of the Tab up to its last cell that is not empty
 * @param {string[][]} input.values - Values of the Tab that was read
 * @returns {object} The Spreadsheet as { spreadsheetId, title, tabId, tabs, currentRange, maxRange, values }
 */
export function formatSpreadsheet(input) {
  const { spreadsheetId, title, tabId, tabs, currentRange, maxRange, values } =
    input;
  return {
    spreadsheetId,
    title,
    tabId,
    tabs,
    currentRange,
    maxRange,
    values,
  };
}
