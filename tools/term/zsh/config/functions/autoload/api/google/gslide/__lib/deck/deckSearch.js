import { _ } from 'golgoth';
import { firostError } from 'firost';
import { callApi } from '../callApi.js';
import { formatDeckFile } from './formatDeckFile.js';

export let __;

const DRIVE_URL = 'https://www.googleapis.com/drive/v3';
const SLIDES_MIME_TYPE = 'application/vnd.google-apps.presentation';
const DEFAULT_LIMIT = 25;
// Largest page that files.list accepts
const MAX_PAGE_SIZE = 1000;
const FIELDS = 'nextPageToken,files(id,name,modifiedTime)';

/**
 * Search the Decks of the whole Drive by title, trashed ones excluded
 * @param {object} options - Options of the search
 * @param {string} [options.query] - Text the title must contain. Every Deck matches without it
 * @param {number|string} [options.limit] - Maximum number of Decks. Throws GSLIDE_INVALID_ARGUMENT if not a positive integer
 * @returns {Promise<object[]>} The Decks, formatted, in the order Drive returns them
 */
export async function deckSearch(options) {
  const { query, limit = DEFAULT_LIMIT } = options;

  const max = __.toLimit(limit);
  const q = __.buildDriveQuery(query);

  const files = [];
  let pageToken = null;
  do {
    const response = await __.callApi('files', {
      baseUrl: DRIVE_URL,
      query: {
        q,
        fields: FIELDS,
        pageSize: Math.min(max - files.length, MAX_PAGE_SIZE),
        pageToken,
        corpora: 'allDrives',
        includeItemsFromAllDrives: true,
        supportsAllDrives: true,
      },
    });
    files.push(..._.get(response, 'files', []));
    pageToken = response.nextPageToken;
  } while (pageToken && files.length < max);

  return _.chain(files).take(max).map(__.formatDeckFile).value();
}

__ = {
  /**
   * Build the Drive query for the Decks whose title contains a text
   * @param {string} [text] - Text the title must contain
   * @returns {string} The Drive query
   */
  buildDriveQuery(text) {
    const clauses = [`mimeType = '${SLIDES_MIME_TYPE}'`, 'trashed = false'];
    if (text) {
      // Backslashes first, so that the ones added for the quotes stay single
      const escaped = text.replaceAll('\\', '\\\\').replaceAll("'", "\\'");
      clauses.push(`name contains '${escaped}'`);
    }
    return clauses.join(' and ');
  },

  /**
   * Convert the limit to a positive integer
   * @param {number|string} limit - The limit, as a number or as typed in a flag
   * @returns {number} The limit
   */
  toLimit(limit) {
    const value =
      _.isString(limit) && limit.trim() === '' ? NaN : Number(limit);
    if (!Number.isInteger(value) || value < 1) {
      throw firostError(
        'GSLIDE_INVALID_ARGUMENT',
        `--limit must be a positive integer, got "${limit}"`,
      );
    }
    return value;
  },

  callApi,
  formatDeckFile,
};
