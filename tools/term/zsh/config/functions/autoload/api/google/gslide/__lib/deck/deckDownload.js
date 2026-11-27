import { DRIVE_URL, callApi } from '../callApi.js';
import { buildDownloadPath } from './buildDownloadPath.js';
import { parseDeckId } from './parseDeckId.js';
import { saveDownload } from './saveDownload.js';

export let __;

/**
 * Download a Google Slides Deck as a PDF, exported through Drive
 * @param {object} options - The Deck, and where to save it
 * @param {string} options.deckId - Deck URL or ID. Throws GSLIDE_DECK_ID_MISSING if empty
 * @param {string} [options.output] - Path of the PDF. Defaults to the slug of the title, in the current directory
 * @returns {Promise<string>} Path of the PDF
 */
export async function deckDownload(options) {
  const deckId = parseDeckId(options.deckId);
  const { title } = await __.callApi(`presentations/${deckId}`, {
    query: { fields: 'title' },
  });
  const pdf = await __.callApi(`files/${deckId}/export`, {
    baseUrl: DRIVE_URL,
    query: { mimeType: 'application/pdf' },
    isBinary: true,
  });

  const filepath = buildDownloadPath({
    deckTitle: title,
    extension: 'pdf',
    output: options.output,
  });
  return await saveDownload(filepath, pdf);
}

__ = {
  callApi,
};
