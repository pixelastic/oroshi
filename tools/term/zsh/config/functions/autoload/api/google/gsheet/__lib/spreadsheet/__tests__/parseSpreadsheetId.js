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
      title: 'returns the gid of a ?gid= URL as a number',
      input: 'https://docs.google.com/spreadsheets/d/sheetA/edit?gid=12',
      expected: { spreadsheetId: 'sheetA', tabId: 12 },
    },
    {
      title: 'returns the gid of a #gid= URL as a number',
      input:
        'https://docs.google.com/spreadsheets/d/sheetA/edit?usp=sharing#gid=12',
      expected: { spreadsheetId: 'sheetA', tabId: 12 },
    },
    {
      title: 'returns the gid 0 as a number',
      input: 'https://docs.google.com/spreadsheets/d/sheetA/edit#gid=0',
      expected: { spreadsheetId: 'sheetA', tabId: 0 },
    },
    {
      title: 'returns a null tabId when the URL has no gid',
      input: 'https://docs.google.com/spreadsheets/d/sheetA/edit?usp=sharing',
      expected: { spreadsheetId: 'sheetA', tabId: null },
    },
  ])('$title', ({ input, expected }) => {
    const actual = parseSpreadsheetId(input);
    expect(actual).toEqual(expected);
  });
});
