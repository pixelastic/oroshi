import { firostError } from 'firost';
import { parseDirectoryId } from '@oroshi/google/parseDirectoryId.js';
import { callApi } from '../callApi.js';
import { formatDeckFile } from './formatDeckFile.js';
import { parseDeckId } from './parseDeckId.js';

export let __;

const DRIVE_URL = 'https://www.googleapis.com/drive/v3';

/**
 * Move a Google Slides Deck to another Drive folder
 * @param {object} options - Id of the Deck and its new folder
 * @param {string} options.deckId - Deck URL or ID. Throws GSLIDE_DECK_ID_MISSING if empty
 * @param {string} options.directory - Folder URL or ID. Throws GSLIDE_MISSING_ARGUMENT if empty
 * @returns {Promise<object>} The Deck, formatted
 */
export async function deckMove(options) {
  // Without a deckId, the endpoint would contain undefined
  if (!options.deckId) {
    throw firostError('GSLIDE_DECK_ID_MISSING', 'Pass the Deck URL or ID');
  }
  if (!options.directory) {
    throw firostError('GSLIDE_MISSING_ARGUMENT', 'Pass --directory');
  }

  const deckId = parseDeckId(options.deckId);
  const path = `files/${deckId}`;

  // Drive removes a parent only by its ID, so the current ones are read first
  const { parents } = await __.callApi(path, {
    baseUrl: DRIVE_URL,
    query: { fields: 'parents', supportsAllDrives: true },
  });
  const response = await __.callApi(path, {
    baseUrl: DRIVE_URL,
    method: 'PATCH',
    query: {
      addParents: parseDirectoryId(options.directory),
      ...(parents && { removeParents: parents.join(',') }),
      fields: 'id,name,modifiedTime',
      supportsAllDrives: true,
    },
  });

  return __.formatDeckFile(response);
}

__ = {
  callApi,
  formatDeckFile,
};
