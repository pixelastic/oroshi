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

  it.each([
    {
      title: 'reads the Tab of the URL gid',
      spreadsheetId:
        'https://docs.google.com/spreadsheets/d/sheetA/edit#gid=42',
      tabId: undefined,
    },
    {
      title: 'reads the Tab of a numeric --tabId over the URL gid',
      spreadsheetId: 'https://docs.google.com/spreadsheets/d/sheetA/edit#gid=0',
      tabId: 42,
    },
    {
      title: 'reads the Tab of a string --tabId over the URL gid',
      spreadsheetId: 'https://docs.google.com/spreadsheets/d/sheetA/edit#gid=0',
      tabId: '42',
    },
  ])('$title', async ({ spreadsheetId, tabId }) => {
    const actual = await spreadsheetRead({ spreadsheetId, tabId });

    expect(actual).toHaveProperty('tabId', 42);
    expect(__).toHaveProperty(
      'callApi.mock.calls.1.0',
      `spreadsheets/sheetA/values/${encodeURIComponent("'Q2'")}`,
    );
  });

  it('throws GSHEET_TAB_NOT_FOUND for an unknown tabId', async () => {
    let actual = null;
    try {
      await spreadsheetRead({ spreadsheetId: 'sheetA', tabId: 99 });
    } catch (error) {
      actual = error;
    }

    expect(actual).toHaveProperty('code', 'GSHEET_TAB_NOT_FOUND');
    expect(__.callApi).toHaveBeenCalledTimes(1);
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

  it('pads the Values and returns the ranges without the Tab name', async () => {
    __.callApi.mockImplementation((path) =>
      path.includes('/values/')
        ? { values: [['a', 'b', 'c'], ['d']] }
        : metadata,
    );

    const actual = await spreadsheetRead({ spreadsheetId: 'sheetA' });

    expect(actual).toHaveProperty('values', [
      ['a', 'b', 'c'],
      ['d', '', ''],
    ]);
    expect(actual).toHaveProperty('currentRange', 'A1:C2');
    expect(actual).toHaveProperty('maxRange', 'A1:C2');
  });

  it.each([
    { rowCount: 101, kept: 100, currentRange: 'A1:A100', isTruncated: true },
    { rowCount: 100, kept: 100, currentRange: 'A1:A100', isTruncated: false },
    { rowCount: 3, kept: 3, currentRange: 'A1:A3', isTruncated: false },
  ])(
    'keeps $kept rows of a Tab of $rowCount rows',
    async ({ rowCount, kept, currentRange, isTruncated }) => {
      __.callApi.mockImplementation((path) =>
        path.includes('/values/')
          ? { values: Array(rowCount).fill(['x']) }
          : metadata,
      );

      const actual = await spreadsheetRead({ spreadsheetId: 'sheetA' });

      expect(actual.values).toHaveLength(kept);
      expect(actual).toHaveProperty('currentRange', currentRange);
      expect(actual).toHaveProperty('maxRange', `A1:A${rowCount}`);
      expect(actual).toHaveProperty('isTruncated', isTruncated);
    },
  );

  it('asks the API for formatted values', async () => {
    await spreadsheetRead({ spreadsheetId: 'sheetA' });

    const actual = __.callApi.mock.calls[1][1];
    expect(actual).toHaveProperty('query.valueRenderOption', 'FORMATTED_VALUE');
  });

  it.each([
    { title: 'Q1', expected: "'Q1'" },
    { title: 'Q1 2026', expected: "'Q1 2026'" },
    { title: "Tim's Q1", expected: "'Tim''s Q1'" },
    { title: "Q1 'draft'", expected: "'Q1 ''draft'''" },
  ])(
    'quotes the Tab title $title in the address',
    async ({ title, expected }) => {
      __.callApi.mockImplementation((path) =>
        path.includes('/values/')
          ? { values: [] }
          : {
              properties: { title: 'Roadmap' },
              sheets: [{ properties: { sheetId: 0, title } }],
            },
      );
      await spreadsheetRead({ spreadsheetId: 'sheetA' });

      const actual = __.callApi.mock.calls[1][0];
      expect(actual).toEqual(
        `spreadsheets/sheetA/values/${encodeURIComponent(expected)}`,
      );
    },
  );

  it('returns empty Values for an empty Tab', async () => {
    __.callApi.mockImplementation((path) =>
      path.includes('/values/') ? {} : metadata,
    );

    const actual = await spreadsheetRead({ spreadsheetId: 'sheetA' });

    expect(actual).toHaveProperty('values', []);
  });
});
