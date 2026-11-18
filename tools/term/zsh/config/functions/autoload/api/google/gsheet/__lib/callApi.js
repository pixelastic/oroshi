import { callApi as googleCallApi } from '@oroshi/google/callApi.js';

const BASE_URL = 'https://sheets.googleapis.com/v4';

/**
 * Call the Google Sheets API
 * @param {string} path - Path of the endpoint
 * @param {object} [options] - Request options of the shared callApi
 * @returns {Promise<object|string>} The response of the API, or the empty body
 */
export async function callApi(path, options = {}) {
  return await googleCallApi(path, {
    baseUrl: BASE_URL,
    ...options,
    errorCode: 'GSHEET_REQUEST_FAILED',
  });
}
