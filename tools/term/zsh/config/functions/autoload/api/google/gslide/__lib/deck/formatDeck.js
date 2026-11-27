import { _ } from 'golgoth';
import { findSlideTitle } from '../slide/findSlideTitle.js';
import { getText } from '../slide/getText.js';
import { toFrame } from '../slide/toFrame.js';
import { toPoints } from '../slide/toPoints.js';

export let __;

/**
 * Format one Deck, as read from presentations.get with the fields mask of
 * buildDeckFields, to give every command the same output
 * @param {object} response - The Deck, as returned by the API
 * @returns {object} The Deck as { deckId, title, url, slides }, each Slide as { slideId, slideIndex, isSkipped, title }
 */
export function formatDeck(response) {
  const { presentationId, title, pageSize, slides } = response;
  const pageSizeInPoints = {
    width: toPoints(pageSize.width),
    height: toPoints(pageSize.height),
  };

  return {
    deckId: presentationId,
    title: title || 'untitled',
    url: `https://docs.google.com/presentation/d/${presentationId}/edit`,
    slides: _.map(slides, (slide, index) => {
      const elements = _.chain(slide.pageElements)
        .map(__.toTextElement)
        .compact()
        .value();
      return {
        slideId: slide.objectId,
        // The API has no index, ours is 1-based
        slideIndex: index + 1,
        isSkipped: slide.slideProperties?.isSkipped === true,
        title: __.findSlideTitle(elements, pageSizeInPoints) ?? '',
      };
    }),
  };
}

__ = {
  /**
   * Convert a page element of the API to a text Element, in points
   * @param {object} pageElement - Page element of the API
   * @returns {object|undefined} The Element, or nothing when it is not a shape with text
   */
  toTextElement(pageElement) {
    const content = getText(pageElement.shape);
    if (!content) {
      return undefined;
    }
    return { type: 'text', ...toFrame(pageElement), text: { content } };
  },

  findSlideTitle,
};
