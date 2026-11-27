import { DRIVE_URL, callApi } from '../callApi.js';
import { formatDeckFile } from './formatDeckFile.js';
import { parseDeckId } from './parseDeckId.js';

export let __;

/**
 * Put a Google Slides Deck in the Drive trash. The Drive delete endpoint is
 * never called, so the Deck can be restored from the trash
 * @param {object} options - Id of the Deck
 * @param {string} options.deckId - Deck URL or ID. Throws GSLIDE_DECK_ID_MISSING if empty
 * @returns {Promise<object>} The Deck, formatted, with trashed: true
 */
export async function deckDelete(options) {
  const deckId = parseDeckId(options.deckId);
  const response = await __.callApi(`files/${deckId}`, {
    baseUrl: DRIVE_URL,
    method: 'PATCH',
    query: {
      fields: 'id,name,modifiedTime,trashed',
      supportsAllDrives: true,
    },
    body: { trashed: true },
  });

  return { ...__.formatDeckFile(response), trashed: response.trashed };
}

__ = {
  callApi,
  formatDeckFile,
};
