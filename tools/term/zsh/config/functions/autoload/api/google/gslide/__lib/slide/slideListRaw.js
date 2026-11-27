import { _ } from 'golgoth';
import { rawColumn } from '@oroshi/api-shared/rawColumn.js';
import { deckRead } from '../deck/deckRead.js';

export let __;

/**
 * List the Slides of a Deck as raw lines, in order. A line holds the slideId,
 * the slideIndex, the title and whether the Slide is skipped
 * @param {object} options - Options of the listing
 * @param {string} options.deckId - Deck URL or ID. Throws GSLIDE_DECK_ID_MISSING if empty
 * @returns {Promise<string>} Raw lines, joined with a newline
 */
export async function slideListRaw(options) {
  const deck = await __.deckRead({ deckId: options.deckId });

  return _.chain(deck.slides).map(__.toLine).join('\n').value();
}

__ = {
  /**
   * Turn one Slide into a raw line
   * @param {object} slide - Slide, as returned by deckRead
   * @returns {string} The Slide fields, separated by ▮
   */
  toLine(slide) {
    return _.chain([
      slide.slideId,
      slide.slideIndex,
      slide.title,
      slide.isSkipped,
    ])
      .map((value) => rawColumn(value))
      .join('▮')
      .value();
  },

  deckRead,
};
