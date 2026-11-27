import { _ } from 'golgoth';
import { findSlideTitle } from '../slide/findSlideTitle.js';

export let __;

const EMU_PER_POINT = 12700;

/**
 * Format one Deck, as read from presentations.get with the fields mask of
 * buildDeckFields, to give every command the same output
 * @param {object} response - The Deck, as returned by the API
 * @returns {object} The Deck as { deckId, title, url, slides }, each Slide as { slideId, slideIndex, isSkipped, title }
 */
export function formatDeck(response) {
  const { presentationId, title, pageSize, slides } = response;
  const pageSizeInPoints = {
    width: __.toPoints(pageSize.width),
    height: __.toPoints(pageSize.height),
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
   * Convert a dimension of the API to points
   * @param {object} dimension - Dimension of the API, as { magnitude, unit } in EMU or PT
   * @returns {number} The dimension in points
   */
  toPoints(dimension) {
    const { magnitude, unit } = dimension;
    return unit === 'PT' ? magnitude : magnitude / EMU_PER_POINT;
  },

  /**
   * Get the plain text of a shape
   * @param {object} shape - Shape of the API
   * @returns {string} The text of the runs, trimmed
   */
  getText(shape) {
    return _.chain(shape.text?.textElements)
      .map('textRun.content')
      .join('')
      .trim()
      .value();
  },

  /**
   * Convert a page element of the API to a text Element, in points
   * @param {object} pageElement - Page element of the API
   * @returns {object|undefined} The Element, or nothing when it is not a shape with text
   */
  toTextElement(pageElement) {
    const { shape, size, transform } = pageElement;
    const content = shape && __.getText(shape);
    if (!content) {
      return undefined;
    }
    return {
      type: 'text',
      position: {
        x: __.toPoints({
          magnitude: transform.translateX ?? 0,
          unit: transform.unit,
        }),
        y: __.toPoints({
          magnitude: transform.translateY ?? 0,
          unit: transform.unit,
        }),
      },
      size: {
        width: __.toPoints(size.width) * (transform.scaleX ?? 1),
        height: __.toPoints(size.height) * (transform.scaleY ?? 1),
      },
      text: { content },
    };
  },

  findSlideTitle,
};
