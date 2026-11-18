/**
 * Extract the Spreadsheet ID from a Google Sheets URL or a bare ID
 * @param {string} urlOrId - URL or Spreadsheet ID
 * @returns {object} { spreadsheetId, tabId }, with a null tabId
 */
export function parseSpreadsheetId(urlOrId) {
  const match = urlOrId.match(/\/spreadsheets\/d\/([^/?#]+)/);
  const spreadsheetId = match ? match[1] : urlOrId;

  return { spreadsheetId, tabId: null };
}
