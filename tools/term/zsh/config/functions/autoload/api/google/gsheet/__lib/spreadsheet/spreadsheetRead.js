import { _ } from 'golgoth';
import { firostError } from 'firost';
import { callApi } from '../callApi.js';
import { buildValues } from './buildValues.js';
import { findTab } from './findTab.js';
import { formatSpreadsheet } from './formatSpreadsheet.js';
import { parseRangeSize } from './parseRangeSize.js';
import { parseRangeStart } from './parseRangeStart.js';
import { parseSpreadsheetId } from './parseSpreadsheetId.js';
import { validateRange } from './validateRange.js';

export let __;

// Rows kept, to keep the output small
const ROW_LIMIT = 100;

/**
 * Read one Tab of a Google Spreadsheet, as formatted Values
 * @param {object} options - Spreadsheet to read
 * @param {string} options.spreadsheetId - Spreadsheet URL or ID. Throws GSHEET_SPREADSHEET_ID_MISSING if empty
 * @param {number|string} [options.tabId] - Id of the Tab to read. Overrides the gid of the URL. The first Tab is read when neither is given
 * @param {string} [options.range] - Range to read in full, without the Row limit, such as B2:D5. Throws GSHEET_RANGE_INVALID if it contains a !
 * @returns {Promise<object>} The Spreadsheet, formatted
 */
export async function spreadsheetRead(options) {
  // Without a spreadsheetId, the endpoint would contain undefined
  if (!options.spreadsheetId) {
    throw firostError(
      'GSHEET_SPREADSHEET_ID_MISSING',
      'Pass the Spreadsheet URL or ID',
    );
  }

  if (options.range) {
    validateRange(options.range);
  }

  const { spreadsheetId, tabId: urlTabId } = parseSpreadsheetId(
    options.spreadsheetId,
  );
  // --tabId overrides the gid of the URL. The bin passes it as a string
  const tabId = _.isNil(options.tabId) ? urlTabId : Number(options.tabId);
  const metadata = await __.callApi(`spreadsheets/${spreadsheetId}`, {
    query: { fields: 'properties.title,sheets.properties(sheetId,title)' },
  });
  // The API calls a Tab a sheet, and its tabId is the sheetId
  const tabs = _.map(metadata.sheets, ({ properties }) => ({
    tabId: properties.sheetId,
    title: properties.title,
  }));
  const tab = findTab(tabs, tabId);

  // The API needs the title of the Tab in the address. Quotes in the title are
  // doubled, per the A1 rules
  const quotedTitle = `'${tab.title.replaceAll("'", "''")}'`;
  // The whole Tab is always read, to know where its data ends
  const tabRows = await __.readRows(spreadsheetId, quotedTitle);

  let built = buildValues({ rows: tabRows, limit: ROW_LIMIT });
  if (options.range) {
    const rangeRows = await __.readRows(
      spreadsheetId,
      `${quotedTitle}!${options.range}`,
    );
    built = {
      ...buildValues({
        rows: rangeRows,
        start: parseRangeStart(options.range),
        size: parseRangeSize(options.range),
      }),
      maxRange: buildValues({ rows: tabRows }).maxRange,
    };
  }
  const { values, currentRange, maxRange, isTruncated } = built;

  return formatSpreadsheet({
    spreadsheetId,
    title: metadata.properties.title,
    tabId: tab.tabId,
    tabs,
    currentRange,
    maxRange,
    isTruncated,
    values,
  });
}

__ = {
  /**
   * Read the formatted rows of an address
   * @param {string} spreadsheetId - Id of the Spreadsheet
   * @param {string} address - Quoted Tab title, with a Range or not
   * @returns {Promise<string[][]>} The rows. The API omits trailing empty cells and rows
   */
  async readRows(spreadsheetId, address) {
    const response = await __.callApi(
      `spreadsheets/${spreadsheetId}/values/${encodeURIComponent(address)}`,
      { query: { valueRenderOption: 'FORMATTED_VALUE' } },
    );
    return response.values || [];
  },
  callApi,
};
