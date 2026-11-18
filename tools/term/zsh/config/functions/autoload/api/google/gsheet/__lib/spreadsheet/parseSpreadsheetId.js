/**
 * Extract the Spreadsheet ID and the Tab id from a Google Sheets URL or a bare ID
 * @param {string} urlOrId - URL or Spreadsheet ID
 * @returns {object} { spreadsheetId, tabId }, with a null tabId when the URL has no gid
 */
export function parseSpreadsheetId(urlOrId) {
  const match = urlOrId.match(/\/spreadsheets\/d\/([^/?#]+)/);
  const spreadsheetId = match ? match[1] : urlOrId;

  // The gid of the URL is the id of the Tab, in the query or in the hash
  const gid = urlOrId.match(/[?#&]gid=(\d+)/);
  const tabId = gid ? Number(gid[1]) : null;

  return { spreadsheetId, tabId };
}
