/**
 * Extract the Deck ID from a Google Slides URL or a bare ID
 * @param {string} urlOrId - URL or Deck ID
 * @returns {string} The Deck ID
 */
export function parseDeckId(urlOrId) {
  const match = urlOrId.match(/\/presentation\/d\/([^/?#]+)/);
  return match ? match[1] : urlOrId;
}
