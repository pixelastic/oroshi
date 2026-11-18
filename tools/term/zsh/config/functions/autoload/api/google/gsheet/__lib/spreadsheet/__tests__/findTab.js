import { findTab } from '../findTab.js';

describe('findTab', () => {
  const tabs = [
    { tabId: 0, title: 'First' },
    { tabId: 7, title: 'Second' },
  ];

  it.each([{ tabId: null }, { tabId: undefined }])(
    'returns the first Tab when tabId is $tabId',
    ({ tabId }) => {
      const actual = findTab(tabs, tabId);
      expect(actual).toEqual({ tabId: 0, title: 'First' });
    },
  );
});
