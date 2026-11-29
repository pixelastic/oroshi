import { parse } from '../parse.js';

describe('parse', () => {
  const lf =
    '1\n00:00:01,500 --> 00:00:03,000\nHello\n\n2\n00:01:02,003 --> 01:00:04,000\nLine one\nLine two\n';
  const cues = [
    { index: 1, start: 1500, end: 3000, text: 'Hello' },
    { index: 2, start: 62003, end: 3604000, text: 'Line one\nLine two' },
  ];

  it.each([
    { title: 'LF line endings', input: lf, expected: cues },
    {
      title: 'CRLF line endings',
      input: lf.replaceAll('\n', '\r\n'),
      expected: cues,
    },
    {
      title: 'a BOM',
      input: `${String.fromCodePoint(0xfeff)}${lf}`,
      expected: cues,
    },
    { title: 'no final newline', input: lf.trimEnd(), expected: cues },
    { title: 'extra blank lines', input: `\n${lf}\n\n\n`, expected: cues },
    { title: 'an empty file', input: '', expected: [] },
  ])('reads cues with $title', ({ input, expected }) => {
    const actual = parse(input);

    expect(actual).toEqual(expected);
  });
});
