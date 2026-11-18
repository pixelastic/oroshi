import { _ } from 'golgoth';
import { formatSpreadsheet } from '../formatSpreadsheet.js';

describe('formatSpreadsheet', () => {
  it('returns the keys in a stable order', () => {
    const actual = formatSpreadsheet({
      values: [['a']],
      isTruncated: false,
      maxRange: 'A1:A1',
      currentRange: 'A1:A1',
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
      'currentRange',
      'maxRange',
      'isTruncated',
      'values',
    ]);
    expect(actual).toHaveProperty('values', [['a']]);
    expect(actual).toHaveProperty('currentRange', 'A1:A1');
    expect(actual).toHaveProperty('maxRange', 'A1:A1');
  });
});
