import { _ } from 'golgoth';

/**
 * Find the Tab to read
 * @param {object[]} tabs - Every Tab of the Spreadsheet, as { tabId, title }
 * @param {number|null} [tabId] - Id of the Tab to find. The first Tab is returned when empty
 * @returns {object} The Tab, as { tabId, title }
 */
export function findTab(tabs, tabId) {
  if (_.isNil(tabId)) {
    return _.first(tabs);
  }
  return _.find(tabs, { tabId });
}
