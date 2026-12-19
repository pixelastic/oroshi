import { shift } from '../shift.js';

describe('shift', () => {
  const cues = [
    { index: 1, start: 1000, end: 2000, text: 'A' },
    { index: 2, start: 3000, end: 4000, text: 'B' },
  ];

  it.each([
    {
      title: 'a positive delay',
      delay: 500,
      expected: [
        { index: 1, start: 1500, end: 2500, text: 'A' },
        { index: 2, start: 3500, end: 4500, text: 'B' },
      ],
    },
    {
      title: 'a negative delay',
      delay: -500,
      expected: [
        { index: 1, start: 500, end: 1500, text: 'A' },
        { index: 2, start: 2500, end: 3500, text: 'B' },
      ],
    },
    {
      title: 'a start clamped to zero',
      delay: -1500,
      expected: [
        { index: 1, start: 0, end: 500, text: 'A' },
        { index: 2, start: 1500, end: 2500, text: 'B' },
      ],
    },
    {
      title: 'a cue dropped when it ends before zero, others renumbered',
      delay: -2500,
      expected: [{ index: 1, start: 500, end: 1500, text: 'B' }],
    },
  ])('moves cues with $title', ({ delay, expected }) => {
    const actual = shift(cues, delay);

    expect(actual).toEqual(expected);
  });

  it('does not change the input', () => {
    shift(cues, 500);

    expect(cues).toHaveProperty('0.start', 1000);
  });
});
