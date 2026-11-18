import { parseRangeStart } from '../parseRangeStart.js';

describe('parseRangeStart', () => {
  it.each([
    { title: 'a block', input: 'B2:D5', expected: { column: 2, row: 2 } },
    { title: 'a cell', input: 'C3', expected: { column: 3, row: 3 } },
    { title: 'a row', input: '12:12', expected: { column: 1, row: 12 } },
    { title: 'a column', input: 'B:B', expected: { column: 2, row: 1 } },
    {
      title: 'a two-letter column',
      input: 'AA7',
      expected: { column: 27, row: 7 },
    },
    {
      title: 'a lowercase block',
      input: 'b2:d5',
      expected: { column: 2, row: 2 },
    },
    {
      title: 'an absolute block',
      input: '$B$2:$D$5',
      expected: { column: 2, row: 2 },
    },
  ])('returns the first cell of $title', ({ input, expected }) => {
    const actual = parseRangeStart(input);

    expect(actual).toEqual(expected);
  });
});
