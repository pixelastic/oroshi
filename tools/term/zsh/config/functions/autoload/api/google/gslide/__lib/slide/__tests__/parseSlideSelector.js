import { parseSlideSelector } from '../parseSlideSelector.js';

describe('parseSlideSelector', () => {
  const slideIds = ['p', 'g1', 'g2'];
  const url = 'https://docs.google.com/presentation/d/deckA/edit#slide=id.g2';

  it.each([
    {
      title: 'the index over the id and the URL',
      options: { deckId: url, slideIndex: 1, slideId: 'g1' },
      expected: { slideId: 'p', slideIndex: 1 },
    },
    {
      title: 'the index given as a string',
      options: { deckId: 'deckA', slideIndex: '2' },
      expected: { slideId: 'g1', slideIndex: 2 },
    },
    {
      title: 'the id over the URL',
      options: { deckId: url, slideId: 'g1' },
      expected: { slideId: 'g1', slideIndex: 2 },
    },
    {
      title: 'the URL when there is no flag',
      options: { deckId: url },
      expected: { slideId: 'g2', slideIndex: 3 },
    },
  ])('picks $title', ({ options, expected }) => {
    const actual = parseSlideSelector(options, slideIds);

    expect(actual).toEqual(expected);
  });

  it.each([
    {
      title: 'no slide is selected',
      options: { deckId: 'deckA' },
      code: 'GSLIDE_SLIDE_NOT_SELECTED',
    },
    {
      title: 'the URL has no slide fragment',
      options: {
        deckId: 'https://docs.google.com/presentation/d/deckA/edit',
      },
      code: 'GSLIDE_SLIDE_NOT_SELECTED',
    },
    {
      title: 'the index is too high',
      options: { deckId: 'deckA', slideIndex: 4 },
      code: 'GSLIDE_SLIDE_INDEX_OUT_OF_RANGE',
    },
    {
      title: 'the index is 0, as it is 1-based',
      options: { deckId: 'deckA', slideIndex: 0 },
      code: 'GSLIDE_SLIDE_INDEX_OUT_OF_RANGE',
    },
    {
      title: 'the index is not a number',
      options: { deckId: 'deckA', slideIndex: 'abc' },
      code: 'GSLIDE_SLIDE_INDEX_OUT_OF_RANGE',
    },
    {
      title: 'the id is unknown',
      options: { deckId: 'deckA', slideId: 'nope' },
      code: 'GSLIDE_SLIDE_NOT_FOUND',
    },
  ])('fails when $title', ({ options, code }) => {
    let actual = null;
    try {
      parseSlideSelector(options, slideIds);
    } catch (error) {
      actual = error;
    }

    expect(actual).toHaveProperty('code', code);
  });
});
