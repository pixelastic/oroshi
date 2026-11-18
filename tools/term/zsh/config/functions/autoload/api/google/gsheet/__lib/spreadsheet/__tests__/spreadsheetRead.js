import { __, spreadsheetRead } from '../spreadsheetRead.js';

describe('spreadsheetRead', () => {
  const metadata = {
    properties: { title: 'Roadmap' },
    sheets: [
      { properties: { sheetId: 0, title: 'Q1' } },
      { properties: { sheetId: 42, title: 'Q2' } },
    ],
  };

  beforeEach(() => {
    vi.spyOn(__, 'callApi').mockImplementation((path) => {
      if (path.includes('/values/')) {
        return { values: [['Name', 'Owner']] };
      }
      return metadata;
    });
  });

  it('throws GSHEET_SPREADSHEET_ID_MISSING without an ID', async () => {
    let actual = null;
    try {
      await spreadsheetRead({});
    } catch (error) {
      actual = error;
    }

    expect(actual).toHaveProperty('code', 'GSHEET_SPREADSHEET_ID_MISSING');
    expect(__.callApi).not.toHaveBeenCalled();
  });

  it('reads the first Tab when the Spreadsheet has several', async () => {
    await spreadsheetRead({ spreadsheetId: 'sheetA' });

    const actual = __.callApi.mock.calls[1][0];
    expect(actual).toEqual(
      `spreadsheets/sheetA/values/${encodeURIComponent("'Q1'")}`,
    );
  });

  it('accepts a Spreadsheet URL', async () => {
    await spreadsheetRead({
      spreadsheetId: 'https://docs.google.com/spreadsheets/d/sheetA/edit',
    });

    const actual = __.callApi.mock.calls[0][0];
    expect(actual).toEqual('spreadsheets/sheetA');
  });

  it('returns the title, the tabId read and the list of Tabs', async () => {
    const actual = await spreadsheetRead({ spreadsheetId: 'sheetA' });

    expect(actual).toHaveProperty('spreadsheetId', 'sheetA');
    expect(actual).toHaveProperty('title', 'Roadmap');
    expect(actual).toHaveProperty('tabId', 0);
    expect(actual).toHaveProperty('tabs', [
      { tabId: 0, title: 'Q1' },
      { tabId: 42, title: 'Q2' },
    ]);
    expect(actual).toHaveProperty('values', [['Name', 'Owner']]);
  });

  it('asks the API for formatted values', async () => {
    await spreadsheetRead({ spreadsheetId: 'sheetA' });

    const actual = __.callApi.mock.calls[1][1];
    expect(actual).toHaveProperty('query.valueRenderOption', 'FORMATTED_VALUE');
  });

  it('quotes the title of the Tab in the address', async () => {
    __.callApi.mockImplementation((path) =>
      path.includes('/values/')
        ? { values: [] }
        : {
            properties: { title: 'Roadmap' },
            sheets: [{ properties: { sheetId: 0, title: "Tim's Q1" } }],
          },
    );
    await spreadsheetRead({ spreadsheetId: 'sheetA' });

    const actual = __.callApi.mock.calls[1][0];
    expect(actual).toEqual(
      `spreadsheets/sheetA/values/${encodeURIComponent("'Tim''s Q1'")}`,
    );
  });

  it('returns empty Values for an empty Tab', async () => {
    __.callApi.mockImplementation((path) =>
      path.includes('/values/') ? {} : metadata,
    );

    const actual = await spreadsheetRead({ spreadsheetId: 'sheetA' });

    expect(actual).toHaveProperty('values', []);
  });
});
