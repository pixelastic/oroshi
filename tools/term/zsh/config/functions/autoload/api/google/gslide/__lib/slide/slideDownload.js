import { _ } from 'golgoth';
import { firostError } from 'firost';
import { callApi } from '../callApi.js';
import { buildDownloadPath } from '../deck/buildDownloadPath.js';
import { parseDeckId } from '../deck/parseDeckId.js';
import { saveDownload } from '../deck/saveDownload.js';
import { parseSlideSelector } from './parseSlideSelector.js';

export let __;

/**
 * Download one Slide of a Google Slides Deck as a PNG, from its largest thumbnail
 * @param {object} options - The Slide, and where to save it
 * @param {string} options.deckId - Deck URL or ID. Throws GSLIDE_DECK_ID_MISSING if empty
 * @param {number|string} [options.slideIndex] - 1-based index of the Slide
 * @param {string} [options.slideId] - Id of the Slide
 * @param {string} [options.output] - Path of the PNG. Defaults to the slug of the title and -slide-N, in the current directory
 * @returns {Promise<string>} Path of the PNG
 */
export async function slideDownload(options) {
  // Without a deckId, the endpoint would contain undefined
  if (!options.deckId) {
    throw firostError('GSLIDE_DECK_ID_MISSING', 'Pass the Deck URL or ID');
  }

  const deckId = parseDeckId(options.deckId);

  // One call gives both the title for the file name and the Slide ids
  const deck = await __.callApi(`presentations/${deckId}`, {
    query: { fields: 'title,slides.objectId' },
  });
  const slideIds = _.map(deck.slides, 'objectId');
  const { slideId, slideIndex } = parseSlideSelector(options, slideIds);

  const { contentUrl } = await __.callApi(
    `presentations/${deckId}/pages/${slideId}/thumbnail`,
    {
      query: {
        'thumbnailProperties.mimeType': 'PNG',
        'thumbnailProperties.thumbnailSize': 'LARGE',
      },
    },
  );
  const png = await __.downloadThumbnail(contentUrl);

  const filepath = buildDownloadPath({
    deckTitle: deck.title,
    slideIndex,
    extension: 'png',
    output: options.output,
  });
  return await saveDownload(filepath, png);
}

__ = {
  /**
   * Download the image of a thumbnail. The URL is tagged with the account, so
   * it needs no authentication
   * @param {string} url - contentUrl of the thumbnail
   * @returns {Promise<Buffer>} The bytes of the PNG
   */
  async downloadThumbnail(url) {
    const response = await __.fetch(url);
    if (!response.ok) {
      throw firostError('GSLIDE_DOWNLOAD_FAILED', `${response.status} ${url}`);
    }
    return Buffer.from(await response.arrayBuffer());
  },

  callApi,
  fetch,
};
