import { validateRange } from '../validateRange.js';

describe('validateRange', () => {
  it.each([
    { title: 'a block', input: 'B2:D5' },
    { title: 'a cell', input: 'C3' },
    { title: 'a row', input: '12:12' },
    { title: 'a column', input: 'B:B' },
  ])('accepts $title', ({ input }) => {
    let actual = null;
    try {
      validateRange(input);
    } catch (error) {
      actual = error;
    }

    expect(actual).toBeNull();
  });

  it.each([
    { title: 'with a Tab name', input: 'Q1!B2:D5' },
    { title: 'with a quoted Tab name', input: "'Q1 2026'!B2:D5" },
  ])('throws GSHEET_RANGE_INVALID for a Range $title', ({ input }) => {
    let actual = null;
    try {
      validateRange(input);
    } catch (error) {
      actual = error;
    }

    expect(actual).toHaveProperty('code', 'GSHEET_RANGE_INVALID');
  });
});
