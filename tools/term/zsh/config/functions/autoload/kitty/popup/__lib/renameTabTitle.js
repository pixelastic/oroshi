const MARKER = '▮';

/**
 * Compute the full tab title after the user typed a new display name
 * Only the part before the first marker changes, the metadata stays untouched
 * @param {string} current - Current full title of the tab
 * @param {string} answer - New display name typed by the user
 * @returns {string} The new title, or the current one if the answer is empty
 */
export function renameTabTitle(current, answer) {
  const name = answer.trim();

  // Nothing typed, keep the old title
  if (!name) {
    return current;
  }

  const index = current.indexOf(MARKER);

  // Plain tab, the name is the whole title
  if (index === -1) {
    return name;
  }

  return `${name}${current.slice(index)}`;
}
