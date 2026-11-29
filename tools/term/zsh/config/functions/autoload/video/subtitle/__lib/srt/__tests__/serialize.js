import { parse } from '../parse.js';
import { serialize } from '../serialize.js';

describe('serialize', () => {
  it('writes cues as SRT', () => {
    const actual = serialize([
      { index: 1, start: 1500, end: 3000, text: 'Hello' },
      { index: 2, start: 62003, end: 3604000, text: 'Line one\nLine two' },
    ]);

    expect(actual).toEqual(
      '1\n00:00:01,500 --> 00:00:03,000\nHello\n\n2\n00:01:02,003 --> 01:00:04,000\nLine one\nLine two\n',
    );
  });

  it('gives back the same cues once parsed', () => {
    const cues = [
      { index: 1, start: 0, end: 999, text: 'A' },
      { index: 2, start: 1000, end: 7261001, text: 'B\nC' },
    ];

    const actual = parse(serialize(cues));

    expect(actual).toEqual(cues);
  });
});
