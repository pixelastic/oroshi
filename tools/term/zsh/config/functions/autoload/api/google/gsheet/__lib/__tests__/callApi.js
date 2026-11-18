import { __ as googleInternals } from '@oroshi/google/callApi.js';
import { callApi } from '../callApi.js';

describe('callApi', () => {
  const response = (status, text) => ({
    ok: status >= 200 && status < 300,
    status,
    text: () => text,
  });

  beforeEach(() => {
    vi.spyOn(googleInternals, 'getConfig').mockReturnValue({
      tokens: { access_token: 'token', expires_at: Date.now() + 3_600_000 },
    });
    vi.spyOn(googleInternals, 'fetch').mockReturnValue(
      response(200, JSON.stringify({ spreadsheetId: 'sheetA' })),
    );
  });

  it('calls the Sheets API', async () => {
    const actual = await callApi('spreadsheets/sheetA');

    expect(actual).toEqual({ spreadsheetId: 'sheetA' });
    const [url, request] = googleInternals.fetch.mock.calls[0];
    expect(url).toEqual('https://sheets.googleapis.com/v4/spreadsheets/sheetA');
    expect(request).toHaveProperty('headers.Authorization', 'Bearer token');
  });

  it('throws GSHEET_REQUEST_FAILED on a failure', async () => {
    googleInternals.fetch.mockReturnValue(response(404, 'NOT_FOUND'));

    let actual = null;
    try {
      await callApi('spreadsheets/sheetA');
    } catch (error) {
      actual = error;
    }

    expect(actual).toHaveProperty('code', 'GSHEET_REQUEST_FAILED');
    expect(actual).toHaveProperty('message', '404 NOT_FOUND');
  });
});
