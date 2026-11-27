import { firostError } from 'firost';
import { callApi } from '../callApi.js';
import { parseDeckId } from '../deck/parseDeckId.js';
import { buildSlideFields } from './buildSlideFields.js';
import { formatSlide } from './formatSlide.js';
import { parseSlideSelector } from './parseSlideSelector.js';
import { readSlideIds } from './readSlideIds.js';

export let __;

/**
 * Read one Slide of a Google Slides Deck
 * @param {object} options - The Deck and the Slide to read
 * @param {string} options.deckId - Deck URL or ID. Throws GSLIDE_DECK_ID_MISSING if empty
 * @param {number|string} [options.slideIndex] - 1-based index of the Slide
 * @param {string} [options.slideId] - Id of the Slide
 * @returns {Promise<object>} The Slide, formatted
 */
export async function slideRead(options) {
  // Without a deckId, the endpoint would contain undefined
  if (!options.deckId) {
    throw firostError('GSLIDE_DECK_ID_MISSING', 'Pass the Deck URL or ID');
  }

  const deckId = parseDeckId(options.deckId);

  const slideIds = await __.readSlideIds(deckId);
  const { slideId, slideIndex } = parseSlideSelector(options, slideIds);

  const slide = await __.callApi(`presentations/${deckId}/pages/${slideId}`, {
    query: { fields: __.buildSlideFields() },
  });
  return __.formatSlide(slide, { slideIndex });
}

__ = {
  callApi,
  buildSlideFields,
  formatSlide,
  readSlideIds,
};
