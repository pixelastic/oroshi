import { _ } from 'golgoth';
import { firostError } from 'firost';
import { callApi } from '../callApi.js';
import { parseDeckId } from '../deck/parseDeckId.js';
import { parseSlideIndex } from './parseSlideIndex.js';
import { readSlideIds } from './readSlideIds.js';
import { slideRead } from './slideRead.js';

export let __;

/**
 * Add a blank Slide to a Google Slides Deck
 * @param {object} options - The Deck and the position of the new Slide
 * @param {string} options.deckId - Deck URL or ID. Throws GSLIDE_DECK_ID_MISSING if empty
 * @param {number|string} [options.slideIndex] - 1-based position of the new Slide, defaults to the end. Throws GSLIDE_SLIDE_INDEX_OUT_OF_RANGE if it is beyond the end
 * @returns {Promise<object>} The new Slide, as slide-read prints it
 */
export async function slideCreate(options) {
  // Without a deckId, the endpoint would contain undefined
  if (!options.deckId) {
    throw firostError('GSLIDE_DECK_ID_MISSING', 'Pass the Deck URL or ID');
  }

  const deckId = parseDeckId(options.deckId);
  const slideIds = await __.readSlideIds(deckId);

  // The new Slide can take any position, including the one after the last
  const slideIndex = _.isNil(options.slideIndex)
    ? slideIds.length + 1
    : parseSlideIndex(options.slideIndex, slideIds.length + 1);

  const response = await __.callApi(`presentations/${deckId}:batchUpdate`, {
    method: 'POST',
    body: {
      requests: [
        {
          createSlide: {
            insertionIndex: slideIndex - 1,
            slideLayoutReference: { predefinedLayout: 'BLANK' },
          },
        },
      ],
    },
  });

  const slideId = response.replies[0].createSlide.objectId;
  return await __.slideRead({ deckId, slideId });
}

__ = {
  callApi,
  readSlideIds,
  slideRead,
};
