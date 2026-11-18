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

    expect(actual).toEqual({
      values: [],
      currentRange: '',
      maxRange: '',
      isTruncated: false,
    });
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

  describe('with a limit', () => {
    const rows = [['a', 'b'], ['c'], ['d', 'e', 'f'], ['g'], ['h']];

    it.each([
      { title: 'under the limit', limit: 10, kept: 5, isTruncated: false },
      { title: 'at the limit', limit: 5, kept: 5, isTruncated: false },
      { title: 'over the limit', limit: 2, kept: 2, isTruncated: true },
    ])('keeps $kept rows $title', ({ limit, kept, isTruncated }) => {
      const actual = buildValues({ rows, limit });

      expect(actual.values).toHaveLength(kept);
      expect(actual).toHaveProperty('isTruncated', isTruncated);
    });

    it('keeps the first rows', () => {
      const actual = buildValues({ rows, limit: 2 });

      expect(actual).toHaveProperty('values', [
        ['a', 'b', ''],
        ['c', '', ''],
      ]);
    });

    it('gives a currentRange of the kept rows and a maxRange of all of them', () => {
      const actual = buildValues({ rows, limit: 2 });

      expect(actual).toHaveProperty('currentRange', 'A1:C2');
      expect(actual).toHaveProperty('maxRange', 'A1:C5');
    });

    it('gives the width of the widest row, even a dropped one', () => {
      const actual = buildValues({ rows, limit: 1 });

      expect(actual).toHaveProperty('values', [['a', 'b', '']]);
      expect(actual).toHaveProperty('currentRange', 'A1:C1');
    });
  });

  describe('with a start cell', () => {
    it.each([
      {
        title: 'a block from B2',
        start: { column: 2, row: 2 },
        rows: [['a', 'b'], ['c']],
        expected: 'B2:C3',
      },
      {
        title: 'a row from A12',
        start: { column: 1, row: 12 },
        rows: [['a', 'b', 'c']],
        expected: 'A12:C12',
      },
      {
        title: 'a block crossing Z',
        start: { column: 26, row: 1 },
        rows: [['a', 'b']],
        expected: 'Z1:AA1',
      },
    ])('gives $expected for $title', ({ start, rows, expected }) => {
      const actual = buildValues({ rows, start });

      expect(actual).toHaveProperty('currentRange', expected);
    });
  });

  describe('with a size', () => {
    it('pads the rows and the columns to the size', () => {
      const actual = buildValues({
        rows: [['a']],
        start: { column: 2, row: 2 },
        size: { width: 2, height: 3 },
      });

      expect(actual).toHaveProperty('values', [
        ['a', ''],
        ['', ''],
        ['', ''],
      ]);
      expect(actual).toHaveProperty('currentRange', 'B2:C4');
    });

    it('takes an open side from the rows', () => {
      const actual = buildValues({
        rows: [['a', 'b'], ['c']],
        size: { width: 1, height: undefined },
      });

      expect(actual).toHaveProperty('currentRange', 'A1:A2');
    });

    it('returns empty Values for no rows and an open side', () => {
      const actual = buildValues({ rows: [], size: { width: 1 } });

      expect(actual).toHaveProperty('values', []);
    });
  });

  it('does not truncate without a limit', () => {
    const rows = Array(500).fill(['a']);

    const actual = buildValues({ rows });

    expect(actual.values).toHaveLength(500);
    expect(actual).toHaveProperty('isTruncated', false);
  });
});
