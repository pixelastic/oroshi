import { parseSlideIndex } from '../parseSlideIndex.js';

describe('parseSlideIndex', () => {
  it.each([
    { title: 'a number', value: 2, expected: 2 },
    { title: 'a string of the command line', value: '2', expected: 2 },
    { title: 'the lowest index', value: 1, expected: 1 },
    { title: 'the highest index', value: 4, expected: 4 },
  ])('accepts $title', ({ value, expected }) => {
    const actual = parseSlideIndex(value, 4);

    expect(actual).toEqual(expected);
  });

  it.each([
    { title: 'zero', value: 0 },
    { title: 'above the maximum', value: 5 },
    { title: 'a decimal', value: 1.5 },
    { title: 'not a number', value: 'two' },
  ])('throws GSLIDE_SLIDE_INDEX_OUT_OF_RANGE with $title', ({ value }) => {
    let actual = null;
    try {
      parseSlideIndex(value, 4);
    } catch (error) {
      actual = error;
    }

    expect(actual).toHaveProperty('code', 'GSLIDE_SLIDE_INDEX_OUT_OF_RANGE');
  });
});
