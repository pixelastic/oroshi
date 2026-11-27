/**
 * Slugify a title for use as a file or directory name
 * @param {string} title - Title to slugify
 * @returns {string} Slugified string
 */
export function slugify(title) {
  return title
    .toLowerCase()
    .normalize('NFD')
    .replace(/[̀-ͯ]/g, '')
    .replace(/[^a-z0-9]+/g, '-')
    .replace(/^-|-$/g, '');
}
