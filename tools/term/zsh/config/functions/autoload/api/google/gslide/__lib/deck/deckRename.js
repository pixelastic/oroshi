import { firostError } from 'firost';
import { callApi } from '../callApi.js';
import { formatDeckFile } from './formatDeckFile.js';
import { parseDeckId } from './parseDeckId.js';

export let __;

const DRIVE_URL = 'https://www.googleapis.com/drive/v3';

/**
 * Rename a Google Slides Deck, through Drive
 * @param {object} options - Id and new title of the Deck
 * @param {string} options.deckId - Deck URL or ID. Throws GSLIDE_DECK_ID_MISSING if empty
 * @param {string} options.title - New title. Throws GSLIDE_MISSING_ARGUMENT if empty
 * @returns {Promise<object>} The Deck, formatted
 */
export async function deckRename(options) {
  // Without a deckId, the endpoint would contain undefined
  if (!options.deckId) {
    throw firostError('GSLIDE_DECK_ID_MISSING', 'Pass the Deck URL or ID');
  }
  // A Deck is never renamed to an empty title
  if (!options.title) {
    throw firostError('GSLIDE_MISSING_ARGUMENT', 'Pass the new title');
  }

  const deckId = parseDeckId(options.deckId);
  const response = await __.callApi(`files/${deckId}`, {
    baseUrl: DRIVE_URL,
    method: 'PATCH',
    query: { fields: 'id,name,modifiedTime', supportsAllDrives: true },
    body: { name: options.title },
  });

  return __.formatDeckFile(response);
}

__ = {
  callApi,
  formatDeckFile,
};
