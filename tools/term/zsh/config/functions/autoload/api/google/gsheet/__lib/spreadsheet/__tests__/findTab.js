import { findTab } from '../findTab.js';

describe('findTab', () => {
  const tabs = [
    { tabId: 0, title: 'First' },
    { tabId: 7, title: 'Second' },
  ];

  it.each([
    { title: 'null', tabId: null, expected: { tabId: 0, title: 'First' } },
    {
      title: 'undefined',
      tabId: undefined,
      expected: { tabId: 0, title: 'First' },
    },
    { title: '7', tabId: 7, expected: { tabId: 7, title: 'Second' } },
  ])('returns the right Tab when tabId is $title', ({ tabId, expected }) => {
    const actual = findTab(tabs, tabId);
    expect(actual).toEqual(expected);
  });

  it('throws GSHEET_TAB_NOT_FOUND for an unknown tabId', () => {
    let actual = null;
    try {
      findTab(tabs, 99);
    } catch (error) {
      actual = error;
    }

    expect(actual).toHaveProperty('code', 'GSHEET_TAB_NOT_FOUND');
  });

  it('lists the existing Tabs in the error', () => {
    let actual = null;
    try {
      findTab(tabs, 99);
    } catch (error) {
      actual = error;
    }

    expect(actual).toHaveProperty(
      'message',
      'No Tab has the tabId 99. Existing Tabs: 0 (First), 7 (Second)',
    );
  });
});
