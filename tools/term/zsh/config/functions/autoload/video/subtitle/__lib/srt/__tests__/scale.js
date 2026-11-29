import { scale } from '../scale.js';

describe('scale', () => {
  it.each([
    {
      title: 'start and end multiplied by the factor',
      cue: { index: 1, start: 1000, end: 2000, text: 'A' },
      factor: 1.001,
      expected: { index: 1, start: 1001, end: 2002, text: 'A' },
    },
    {
      title: 'timestamps rounded to the millisecond',
      cue: { index: 1, start: 1, end: 3, text: 'A' },
      factor: 0.5,
      expected: { index: 1, start: 1, end: 2, text: 'A' },
    },
  ])('returns $title', ({ cue, factor, expected }) => {
    const actual = scale([cue], factor);

    expect(actual).toEqual([expected]);
  });
});
