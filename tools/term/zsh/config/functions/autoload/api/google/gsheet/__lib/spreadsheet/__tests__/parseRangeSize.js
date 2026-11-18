import { parseRangeSize } from '../parseRangeSize.js';

describe('parseRangeSize', () => {
  it.each([
    {
      title: 'a block',
      input: 'B2:D5',
      expected: { width: 3, height: 4 },
    },
    { title: 'a cell', input: 'C3', expected: { width: 1, height: 1 } },
    {
      title: 'a row',
      input: '12:12',
      expected: { width: undefined, height: 1 },
    },
    {
      title: 'a column',
      input: 'B:B',
      expected: { width: 1, height: undefined },
    },
    {
      title: 'a block crossing Z',
      input: 'Z1:AB2',
      expected: { width: 3, height: 2 },
    },
    {
      title: 'a lowercase absolute block',
      input: '$b$2:$d$5',
      expected: { width: 3, height: 4 },
    },
  ])('returns the size of $title', ({ input, expected }) => {
    const actual = parseRangeSize(input);

    expect(actual).toEqual(expected);
  });
});
