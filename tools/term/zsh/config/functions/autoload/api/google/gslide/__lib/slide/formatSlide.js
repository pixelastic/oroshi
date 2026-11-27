import { _ } from 'golgoth';
import { getText } from './getText.js';
import { toFrame } from './toFrame.js';

export let __;

/**
 * Format one Slide, as read from presentations.pages.get with the fields mask
 * of buildSlideFields, in our own syntax
 * @param {object} slide - The Slide, as returned by the API
 * @param {object} options - Options of the format
 * @param {number} options.slideIndex - 1-based index of the Slide in its Deck, which the API does not give
 * @returns {object} The Slide as { slideId, slideIndex, isSkipped, notes, elements }
 */
export function formatSlide(slide, options) {
  const { slideProperties, pageElements } = slide;

  return {
    slideId: slide.objectId,
    slideIndex: options.slideIndex,
    isSkipped: slideProperties?.isSkipped === true,
    notes: __.getNotes(slideProperties?.notesPage),
    elements: __.formatElements(pageElements),
  };
}

__ = {
  /**
   * Get the speaker notes of a Slide
   * @param {object} [notesPage] - Notes page of the API
   * @returns {string} The notes, or an empty string when there are none
   */
  getNotes(notesPage) {
    const notesId = notesPage?.notesProperties?.speakerNotesObjectId;
    if (!notesId) {
      return '';
    }
    const notesShape = _.find(notesPage.pageElements, { objectId: notesId });
    return getText(notesShape?.shape);
  },

  /**
   * Format page elements, in their stacking order
   * @param {object[]} [pageElements] - Page elements of the API, back to front
   * @returns {object[]} The Elements
   */
  formatElements(pageElements) {
    return _.map(pageElements, __.formatElement);
  },

  /**
   * Format one page element
   * @param {object} pageElement - Page element of the API
   * @returns {object} The Element as { elementId, type, position, size, <type> }
   */
  formatElement(pageElement) {
    const { type, body } = __.getTypeAndBody(pageElement);
    return {
      elementId: pageElement.objectId,
      type,
      ...toFrame(pageElement),
      [type]: body,
    };
  },

  /**
   * Find the type of a page element, and the fields that belong to it
   * @param {object} pageElement - Page element of the API
   * @returns {{type: string, body: object}} The type, and its fields
   */
  getTypeAndBody(pageElement) {
    const { shape, image, line, video, table, elementGroup } = pageElement;

    if (shape) {
      const content = getText(shape);
      if (content) {
        return { type: 'text', body: { content } };
      }
      return { type: 'shape', body: { shapeType: shape.shapeType } };
    }
    if (image) {
      return { type: 'image', body: { url: image.contentUrl } };
    }
    if (line) {
      return { type: 'line', body: { lineType: line.lineType } };
    }
    if (video) {
      return { type: 'video', body: { url: video.url } };
    }
    if (table) {
      return { type: 'table', body: __.formatTable(table) };
    }
    if (elementGroup) {
      return {
        type: 'group',
        body: { elements: __.formatElements(elementGroup.children) },
      };
    }
    return { type: 'unknown', body: {} };
  },

  /**
   * Format a table
   * @param {object} table - Table of the API
   * @returns {{rows: number, columns: number, cells: string[][]}} The size of the table, and the text of its cells by row
   */
  formatTable(table) {
    return {
      rows: table.rows,
      columns: table.columns,
      cells: _.map(table.tableRows, (row) => _.map(row.tableCells, getText)),
    };
  },
};
