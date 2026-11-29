import { parseSubtitleOptions } from '../parseSubtitleOptions.js';

describe('parseSubtitleOptions', () => {
  it.each([
    {
      title: 'the path, tag and title of the language',
      input: ['--subtitlePath', '/tmp/a.srt', '--subtitleLang', 'fr'],
      expected: { path: '/tmp/a.srt', tag: 'fre', title: 'Français' },
    },
    {
      title: 'the name as title, overriding the language title',
      input: ['--subtitleLang', 'fr', '--subtitleName', 'Français (forcés)'],
      expected: { tag: 'fre', title: 'Français (forcés)' },
    },
  ])('returns $title', ({ input, expected }) => {
    const actual = parseSubtitleOptions(input);

    expect(actual).toEqual(expected);
  });

  it('fails on an unknown language', () => {
    let actual = null;
    try {
      parseSubtitleOptions(['--subtitleLang', 'xx']);
    } catch (err) {
      actual = err;
    }

    expect(actual).toHaveProperty('message', 'Unknown subtitle language: xx');
  });
});
