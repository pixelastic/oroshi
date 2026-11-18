import { buildValues } from '../buildValues.js';

describe('buildValues', () => {
  it.each([
    {
      title: 'pads a short row with empty strings',
      input: [['a', 'b', 'c'], ['d']],
      expected: [
        ['a', 'b', 'c'],
        ['d', '', ''],
      ],
    },
    {
      title: 'keeps an empty row in the middle at its position',
      input: [['a', 'b'], [], ['c', 'd']],
      expected: [
        ['a', 'b'],
        ['', ''],
        ['c', 'd'],
      ],
    },
  ])('$title', ({ input, expected }) => {
    const actual = buildValues({ rows: input });

    expect(actual).toHaveProperty('values', expected);
  });

  it('returns an empty array and empty ranges for no rows', () => {
    const actual = buildValues({ rows: [] });

    expect(actual).toEqual({ values: [], currentRange: '', maxRange: '' });
  });

  it.each([
    {
      title: 'three rows of three columns',
      rows: [
        ['a', 'b', 'c'],
        ['d', 'e', 'f'],
        ['g', 'h', 'i'],
      ],
      expected: 'A1:C3',
    },
    {
      title: 'a row of 26 columns',
      rows: [Array(26).fill('x')],
      expected: 'A1:Z1',
    },
    {
      title: 'a row of 27 columns',
      rows: [Array(27).fill('x'), ['y']],
      expected: 'A1:AA2',
    },
    {
      title: 'a row of 703 columns',
      rows: [Array(703).fill('x')],
      expected: 'A1:AAA1',
    },
  ])('gives $expected for $title', ({ rows, expected }) => {
    const actual = buildValues({ rows });

    expect(actual).toHaveProperty('currentRange', expected);
  });

  it('returns the same range for the current and the max range', () => {
    const actual = buildValues({ rows: [['a', 'b'], ['c']] });

    expect(actual).toHaveProperty('currentRange', 'A1:B2');
    expect(actual).toHaveProperty('maxRange', actual.currentRange);
  });
});
