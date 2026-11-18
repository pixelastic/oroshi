import { _ } from 'golgoth';
import { formatSpreadsheet } from '../formatSpreadsheet.js';

describe('formatSpreadsheet', () => {
  it('returns the keys in a stable order', () => {
    const actual = formatSpreadsheet({
      values: [['a']],
      tabs: [{ tabId: 0, title: 'First' }],
      tabId: 0,
      title: 'Roadmap',
      spreadsheetId: 'sheetA',
    });

    expect(_.keys(actual)).toEqual([
      'spreadsheetId',
      'title',
      'tabId',
      'tabs',
      'values',
    ]);
    expect(actual).toHaveProperty('values', [['a']]);
  });
});
