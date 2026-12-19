import { resolveLanguage } from '../resolveLanguage.js';

describe('resolveLanguage', () => {
  it.each([
    { title: 'fr', input: 'fr', expected: { tag: 'fre', title: 'Français' } },
    { title: 'fre', input: 'fre', expected: { tag: 'fre', title: 'Français' } },
    { title: 'fra', input: 'fra', expected: { tag: 'fre', title: 'Français' } },
    { title: 'en', input: 'en', expected: { tag: 'eng', title: 'English' } },
    { title: 'eng', input: 'eng', expected: { tag: 'eng', title: 'English' } },
    {
      title: 'uppercase',
      input: 'FR',
      expected: { tag: 'fre', title: 'Français' },
    },
  ])('resolves $title', ({ input, expected }) => {
    const actual = resolveLanguage(input);

    expect(actual).toEqual(expected);
  });

  it('throws a clear error for an unknown language', () => {
    let actual = null;
    try {
      resolveLanguage('xx');
    } catch (err) {
      actual = err;
    }

    expect(actual).toHaveProperty('message', 'Unknown subtitle language: xx');
  });
});
