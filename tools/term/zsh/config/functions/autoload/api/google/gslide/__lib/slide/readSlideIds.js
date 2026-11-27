import { _ } from 'golgoth';
import { callApi } from '../callApi.js';

export let __;

/**
 * Read the ids of the Slides of a Deck, in order
 * @param {string} deckId - Deck ID
 * @returns {Promise<string[]>} The Slide ids. The API has no index, the order of the ids gives it
 */
export async function readSlideIds(deckId) {
  const deck = await __.callApi(`presentations/${deckId}`, {
    query: { fields: 'slides.objectId' },
  });
  return _.map(deck.slides, 'objectId');
}

__ = {
  callApi,
};
