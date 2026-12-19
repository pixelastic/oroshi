import { segmentsToSrt } from '../segmentsToSrt.js';
import { parse } from '../srt/index.js';

describe('segmentsToSrt', () => {
  it.each([
    {
      title: 'converts seconds to timestamps',
      input: [{ start: 1.5, end: 2.25, text: 'Hello' }],
      expected: '1\n00:00:01,500 --> 00:00:02,250\nHello\n',
    },
    {
      title: 'numbers cues from 1',
      input: [
        { start: 0, end: 1, text: 'A' },
        { start: 1, end: 2, text: 'B' },
      ],
      expected:
        '1\n00:00:00,000 --> 00:00:01,000\nA\n\n2\n00:00:01,000 --> 00:00:02,000\nB\n',
    },
    {
      title: 'trims the text of each cue',
      input: [{ start: 0, end: 1, text: '  Hello world \n' }],
      expected: '1\n00:00:00,000 --> 00:00:01,000\nHello world\n',
    },
    {
      title: 'rounds milliseconds',
      input: [{ start: 0.0004, end: 1.2346, text: 'A' }],
      expected: '1\n00:00:00,000 --> 00:00:01,235\nA\n',
    },
    {
      title: 'handles timestamps over one hour',
      input: [{ start: 3723.004, end: 36000, text: 'A' }],
      expected: '1\n01:02:03,004 --> 10:00:00,000\nA\n',
    },
    {
      title: 'returns an empty string for no segments',
      input: [],
      expected: '',
    },
    {
      title: 'skips segments with empty text',
      input: [
        { start: 0, end: 1, text: 'A' },
        { start: 1, end: 2, text: '  ' },
        { start: 2, end: 3, text: 'B' },
      ],
      expected:
        '1\n00:00:00,000 --> 00:00:01,000\nA\n\n2\n00:00:02,000 --> 00:00:03,000\nB\n',
    },
  ])('$title', ({ input, expected }) => {
    const actual = segmentsToSrt(input);
    expect(actual).toEqual(expected);
  });

  it('outputs text that parses back', () => {
    const input = [
      { start: 1.5, end: 2.25, text: ' Hello' },
      { start: 3723.004, end: 3725, text: 'World ' },
    ];

    const actual = parse(segmentsToSrt(input));

    const expected = [
      { index: 1, start: 1500, end: 2250, text: 'Hello' },
      { index: 2, start: 3723004, end: 3725000, text: 'World' },
    ];
    expect(actual).toEqual(expected);
  });
});
