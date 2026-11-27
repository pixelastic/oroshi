import { findSlideTitle } from '../findSlideTitle.js';

describe('findSlideTitle', () => {
  const pageSize = { width: 720, height: 405 };

  /**
   * Build a text Element in points
   * @param {string} content - Text of the Element
   * @param {object} frame - Position and size overrides
   * @returns {object} The Element
   */
  function text(content, frame = {}) {
    return {
      type: 'text',
      position: { x: 40, y: 30 },
      size: { width: 200, height: 60 },
      text: { content },
      ...frame,
    };
  }

  it.each([
    {
      title: 'returns the text of the element closest to the top-left corner',
      elements: [
        text('Footer', { position: { x: 40, y: 300 } }),
        text('Title', { position: { x: 40, y: 30 } }),
        text('Side', { position: { x: 400, y: 20 } }),
      ],
      expected: 'Title',
    },
    {
      title: 'ignores elements outside the page',
      elements: [
        text('Off the left', { position: { x: -300, y: 0 } }),
        text('Off the bottom', {
          position: { x: 0, y: 380 },
          size: { width: 100, height: 60 },
        }),
        text('Visible', { position: { x: 300, y: 200 } }),
      ],
      expected: 'Visible',
    },
    {
      title: 'ignores empty and non-text elements',
      elements: [
        text('', { position: { x: 0, y: 0 } }),
        text('   ', { position: { x: 0, y: 0 } }),
        {
          type: 'image',
          position: { x: 0, y: 0 },
          size: { width: 100, height: 100 },
          image: { url: 'https://example.com/a.png' },
        },
        text('Real', { position: { x: 100, y: 100 } }),
      ],
      expected: 'Real',
    },
  ])('$title', ({ elements, expected }) => {
    const actual = findSlideTitle(elements, pageSize);

    expect(actual).toEqual(expected);
  });

  it.each([
    { title: 'there are no elements', elements: [] },
    {
      title: 'every element is outside the page',
      elements: [text('Gone', { position: { x: 1000, y: 1000 } })],
    },
  ])('returns nothing when $title', ({ elements }) => {
    const actual = findSlideTitle(elements, pageSize);

    expect(actual).toBeUndefined();
  });
});
