import { _ } from 'golgoth';
import { firostError } from 'firost';
import { callApi } from '../callApi.js';
import { buildValues } from './buildValues.js';
import { findTab } from './findTab.js';
import { formatSpreadsheet } from './formatSpreadsheet.js';
import { parseSpreadsheetId } from './parseSpreadsheetId.js';

export let __;

// Rows kept, to keep the output small
const ROW_LIMIT = 100;

/**
 * Read one Tab of a Google Spreadsheet, as formatted Values
 * @param {object} options - Spreadsheet to read
 * @param {string} options.spreadsheetId - Spreadsheet URL or ID. Throws GSHEET_SPREADSHEET_ID_MISSING if empty
 * @param {number|string} [options.tabId] - Id of the Tab to read. Overrides the gid of the URL. The first Tab is read when neither is given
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
  const address = encodeURIComponent(`'${tab.title.replaceAll("'", "''")}'`);
  const response = await __.callApi(
    `spreadsheets/${spreadsheetId}/values/${address}`,
    { query: { valueRenderOption: 'FORMATTED_VALUE' } },
  );

  const { values, currentRange, maxRange, isTruncated } = buildValues({
    rows: response.values || [],
    limit: ROW_LIMIT,
  });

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
  callApi,
};
