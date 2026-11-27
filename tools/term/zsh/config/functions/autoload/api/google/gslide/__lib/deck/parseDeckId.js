import { firostError } from 'firost';

/**
 * Extract the Deck ID from a Google Slides URL or a bare ID
 * @param {string} urlOrId - URL or Deck ID. Throws GSLIDE_DECK_ID_MISSING if empty
 * @returns {string} The Deck ID
 */
export function parseDeckId(urlOrId) {
  // Without a deckId, the endpoint would contain undefined
  if (!urlOrId) {
    throw firostError('GSLIDE_DECK_ID_MISSING', 'Pass the Deck URL or ID');
  }

  const match = urlOrId.match(/\/presentation\/d\/([^/?#]+)/);
  return match ? match[1] : urlOrId;
}
