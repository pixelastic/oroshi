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
    {
      title: 'the English tag and title with --english',
      input: ['--english'],
      expected: { tag: 'eng', title: 'English' },
    },
    {
      title: 'the French tag and title with --french',
      input: ['--french'],
      expected: { tag: 'fre', title: 'Français' },
    },
    {
      title: 'the language option over the shortcut',
      input: ['--english', '--subtitleLang', 'fr'],
      expected: { tag: 'fre', title: 'Français' },
    },
    {
      title: 'the name as title with a shortcut',
      input: ['--english', '--subtitleName', 'Forced'],
      expected: { tag: 'eng', title: 'Forced' },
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

  it('fails when both shortcuts are given', () => {
    let actual = null;
    try {
      parseSubtitleOptions(['--english', '--french']);
    } catch (err) {
      actual = err;
    }

    expect(actual).toHaveProperty(
      'message',
      '--english and --french cannot be used together',
    );
  });
});
