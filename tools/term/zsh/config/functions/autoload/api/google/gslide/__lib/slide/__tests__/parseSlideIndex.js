import { parseSlideIndex } from '../parseSlideIndex.js';

describe('parseSlideIndex', () => {
  it.each([
    { title: 'a number', input: 2, expected: 2 },
    { title: 'a string of the command line', input: '2', expected: 2 },
    { title: 'the lowest index', input: 1, expected: 1 },
    { title: 'the highest index', input: 4, expected: 4 },
  ])('accepts $title', ({ input, expected }) => {
    const actual = parseSlideIndex(input, 4);

    expect(actual).toEqual(expected);
  });

  it.each([
    { title: 'zero', input: 0 },
    { title: 'above the maximum', input: 5 },
    { title: 'a decimal', input: 1.5 },
    { title: 'not a number', input: 'two' },
  ])('throws GSLIDE_SLIDE_INDEX_OUT_OF_RANGE with $title', ({ input }) => {
    let actual = null;
    try {
      parseSlideIndex(input, 4);
    } catch (error) {
      actual = error;
    }

    expect(actual).toHaveProperty('code', 'GSLIDE_SLIDE_INDEX_OUT_OF_RANGE');
  });
});
