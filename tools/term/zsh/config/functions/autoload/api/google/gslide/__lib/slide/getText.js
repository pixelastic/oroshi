import { _ } from 'golgoth';

/**
 * Get the plain text of a shape or of a table cell
 * @param {object} [container] - Shape or table cell of the API
 * @returns {string} The text of the runs, trimmed
 */
export function getText(container) {
  return _.chain(container?.text?.textElements)
    .map('textRun.content')
    .join('')
    .trim()
    .value();
}
