import { _ } from 'golgoth';
import { firostError } from 'firost';
import { callApi } from '../callApi.js';
import { parseDeckId } from '../deck/parseDeckId.js';
import { parseSlideIndex } from './parseSlideIndex.js';
import { parseSlideSelector } from './parseSlideSelector.js';
import { readSlideIds } from './readSlideIds.js';

export let __;

/**
 * Move one Slide of a Google Slides Deck to another position
 * @param {object} options - The Deck, the Slide to move and its target
 * @param {string} options.deckId - Deck URL or ID. Throws GSLIDE_DECK_ID_MISSING if empty
 * @param {number|string} [options.slideIndex] - 1-based index of the Slide to move
 * @param {string} [options.slideId] - Id of the Slide to move
 * @param {number|string} options.to - 1-based index the Slide has after the move. Throws GSLIDE_MISSING_ARGUMENT if empty, GSLIDE_SLIDE_INDEX_OUT_OF_RANGE if it is not in the Deck
 * @returns {Promise<{slideId: string, slideIndex: number}>} The moved Slide and its new 1-based index
 */
export async function slideMove(options) {
  // Without a deckId, the endpoint would contain undefined
  if (!options.deckId) {
    throw firostError('GSLIDE_DECK_ID_MISSING', 'Pass the Deck URL or ID');
  }
  // Without a target, the Slide would have nowhere to go
  if (_.isNil(options.to)) {
    throw firostError('GSLIDE_MISSING_ARGUMENT', 'Pass --to');
  }

  const deckId = parseDeckId(options.deckId);
  const slideIds = await __.readSlideIds(deckId);
  const { slideId, slideIndex } = parseSlideSelector(options, slideIds);
  const to = parseSlideIndex(options.to, slideIds.length);

  // The API counts the insertionIndex before the Slide leaves its position, so
  // a move forward must skip the Slide itself
  const insertionIndex = to > slideIndex ? to : to - 1;
  await __.callApi(`presentations/${deckId}:batchUpdate`, {
    method: 'POST',
    body: {
      requests: [
        { updateSlidesPosition: { slideObjectIds: [slideId], insertionIndex } },
      ],
    },
  });

  return { slideId, slideIndex: to };
}

__ = {
  callApi,
  readSlideIds,
};
