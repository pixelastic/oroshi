import { highlightCode } from '../highlight.js';

describe('highlightCode', () => {
  const styles = {
    keyword: { color: '#111111', bold: true },
    string: { color: '#222222' },
    comment: { color: '#333333' },
  };
  const styleOf = (scope) => styles[scope];

  it.each([
    {
      title: 'splits the code into lines of styled tokens',
      code: 'const a = 1;\n\nlet b',
      expected: [
        [{ text: 'const', ...styles.keyword }, { text: ' a = 1;' }],
        [],
        [{ text: 'let', ...styles.keyword }, { text: ' b' }],
      ],
    },
    {
      title: 'keeps the style of a token spanning several lines',
      code: '/* a\nb */',
      expected: [
        [{ text: '/* a', ...styles.comment }],
        [{ text: 'b */', ...styles.comment }],
      ],
    },
    {
      title: 'gives an unmapped scope the style of its parent',
      code: '"a\\n"',
      expected: [[{ text: '"a\\n"', ...styles.string }]],
    },
  ])('$title', ({ code, expected }) => {
    const actual = highlightCode(code, 'js', styleOf);

    expect(actual).toEqual(expected);
  });

  it.each([
    { language: 'dockerfile', code: 'FROM node' },
    { language: 'vim', code: 'let g:a = 1' },
    { language: 'zsh', code: 'local a=1' },
  ])('knows the language $language', ({ language, code }) => {
    const actual = highlightCode(code, language, styleOf);

    expect(actual).toEqual(expect.any(Array));
  });

  it.each([{ input: '' }, { input: 'nope' }])(
    'does not highlight the language "$input"',
    ({ input }) => {
      const actual = highlightCode('const a', input, styleOf);

      expect(actual).toBeUndefined();
    },
  );
});
