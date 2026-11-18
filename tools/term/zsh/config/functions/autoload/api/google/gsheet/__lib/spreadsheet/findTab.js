import { _ } from 'golgoth';
import { firostError } from 'firost';

/**
 * Find the Tab to read
 * @param {object[]} tabs - Every Tab of the Spreadsheet, as { tabId, title }
 * @param {number|null} [tabId] - Id of the Tab to find. The first Tab is returned when empty. Throws GSHEET_TAB_NOT_FOUND if no Tab has this id
 * @returns {object} The Tab, as { tabId, title }
 */
export function findTab(tabs, tabId) {
  if (_.isNil(tabId)) {
    return _.first(tabs);
  }

  const tab = _.find(tabs, { tabId });
  if (!tab) {
    const existing = _.map(tabs, (existingTab) => {
      return `${existingTab.tabId} (${existingTab.title})`;
    });
    throw firostError(
      'GSHEET_TAB_NOT_FOUND',
      `No Tab has the tabId ${tabId}. Existing Tabs: ${existing.join(', ')}`,
    );
  }
  return tab;
}
