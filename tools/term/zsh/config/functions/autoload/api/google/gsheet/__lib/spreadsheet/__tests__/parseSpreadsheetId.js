import { parseSpreadsheetId } from '../parseSpreadsheetId.js';

describe('parseSpreadsheetId', () => {
  it.each([
    {
      title: 'returns the ID of a full Spreadsheet URL',
      input: 'https://docs.google.com/spreadsheets/d/sheetA/edit',
      expected: { spreadsheetId: 'sheetA', tabId: null },
    },
    {
      title: 'returns a bare ID as it is',
      input: 'sheetA',
      expected: { spreadsheetId: 'sheetA', tabId: null },
    },
    {
      title: 'ignores everything after the ID in the URL',
      input:
        'https://docs.google.com/spreadsheets/d/sheetA/edit?usp=sharing#gid=12',
      expected: { spreadsheetId: 'sheetA', tabId: null },
    },
  ])('$title', ({ input, expected }) => {
    const actual = parseSpreadsheetId(input);
    expect(actual).toEqual(expected);
  });
});
