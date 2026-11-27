import { _ } from 'golgoth';
import { firostError } from 'firost';

export let __;

/**
 * Find the Slide to read. The index wins over the id, and the id wins over the
 * #slide=id.<objectId> of the Deck URL
 * @param {object} options - What selects the Slide
 * @param {string} options.deckId - Deck URL or ID, the URL can carry the Slide
 * @param {number|string} [options.slideIndex] - 1-based index of the Slide. Throws GSLIDE_SLIDE_INDEX_OUT_OF_RANGE if it is not in the Deck
 * @param {string} [options.slideId] - Id of the Slide. Throws GSLIDE_SLIDE_NOT_FOUND if the Deck has no such Slide
 * @param {string[]} slideIds - Ids of every Slide of the Deck, in order
 * @returns {{slideId: string, slideIndex: number}} The selected Slide. Throws GSLIDE_SLIDE_NOT_SELECTED if nothing selects it
 */
export function parseSlideSelector(options, slideIds) {
  const { deckId, slideIndex, slideId } = options;

  if (!_.isNil(slideIndex)) {
    return __.fromIndex(slideIndex, slideIds);
  }

  const id = slideId ?? __.getUrlSlideId(deckId);
  if (!id) {
    throw firostError(
      'GSLIDE_SLIDE_NOT_SELECTED',
      'Pass --slideIndex, --slideId or a URL ending with #slide=id.<slideId>',
    );
  }

  const index = _.indexOf(slideIds, id);
  if (index === -1) {
    throw firostError(
      'GSLIDE_SLIDE_NOT_FOUND',
      `No Slide has the slideId ${id}. Existing Slides: ${slideIds.join(', ')}`,
    );
  }
  return { slideId: id, slideIndex: index + 1 };
}

__ = {
  /**
   * Select a Slide by its 1-based index
   * @param {number|string} slideIndex - 1-based index, as a number or a string of the command line
   * @param {string[]} slideIds - Ids of every Slide of the Deck, in order
   * @returns {{slideId: string, slideIndex: number}} The selected Slide
   */
  fromIndex(slideIndex, slideIds) {
    const index = Number(slideIndex);
    if (!Number.isInteger(index) || index < 1 || index > slideIds.length) {
      throw firostError(
        'GSLIDE_SLIDE_INDEX_OUT_OF_RANGE',
        `The slideIndex ${slideIndex} is not between 1 and ${slideIds.length}`,
      );
    }
    return { slideId: slideIds[index - 1], slideIndex: index };
  },

  /**
   * Get the slideId of a Deck URL
   * @param {string} deckId - Deck URL or ID
   * @returns {string|undefined} The id after #slide=id., or nothing
   */
  getUrlSlideId(deckId) {
    return deckId.match(/#slide=id\.([^&]+)/)?.[1];
  },
};
