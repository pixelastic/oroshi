import { firostError } from 'firost';
import { callApi } from '../callApi.js';
import { buildDeckFields } from './buildDeckFields.js';
import { formatDeck } from './formatDeck.js';
import { parseDeckId } from './parseDeckId.js';

export let __;

/**
 * Read a Google Slides Deck, with a light list of its Slides
 * @param {object} options - Id of the Deck
 * @param {string} options.deckId - Deck URL or ID. Throws GSLIDE_DECK_ID_MISSING if empty
 * @returns {Promise<object>} The Deck, formatted
 */
export async function deckRead(options) {
  // Without a deckId, the endpoint would contain undefined
  if (!options.deckId) {
    throw firostError('GSLIDE_DECK_ID_MISSING', 'Pass the Deck URL or ID');
  }

  const deckId = parseDeckId(options.deckId);
  const response = await __.callApi(`presentations/${deckId}`, {
    query: { fields: __.buildDeckFields() },
  });
  return __.formatDeck(response);
}

__ = {
  callApi,
  buildDeckFields,
  formatDeck,
};
