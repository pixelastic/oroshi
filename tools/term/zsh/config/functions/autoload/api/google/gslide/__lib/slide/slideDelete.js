import { firostError } from 'firost';
import { callApi } from '../callApi.js';
import { parseDeckId } from '../deck/parseDeckId.js';
import { parseSlideSelector } from './parseSlideSelector.js';
import { readSlideIds } from './readSlideIds.js';

export let __;

/**
 * Delete one Slide of a Google Slides Deck
 * @param {object} options - The Deck and the Slide to delete
 * @param {string} options.deckId - Deck URL or ID. Throws GSLIDE_DECK_ID_MISSING if empty
 * @param {number|string} [options.slideIndex] - 1-based index of the Slide
 * @param {string} [options.slideId] - Id of the Slide
 * @returns {Promise<{slideId: string}>} The id of the deleted Slide
 */
export async function slideDelete(options) {
  // Without a deckId, the endpoint would contain undefined
  if (!options.deckId) {
    throw firostError('GSLIDE_DECK_ID_MISSING', 'Pass the Deck URL or ID');
  }

  const deckId = parseDeckId(options.deckId);
  const slideIds = await __.readSlideIds(deckId);
  const { slideId } = parseSlideSelector(options, slideIds);

  await __.callApi(`presentations/${deckId}:batchUpdate`, {
    method: 'POST',
    body: { requests: [{ deleteObject: { objectId: slideId } }] },
  });

  return { slideId };
}

__ = {
  callApi,
  readSlideIds,
};
