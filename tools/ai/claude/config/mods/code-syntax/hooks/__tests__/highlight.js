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
      input: 'const a = 1;\n\nlet b',
      expected: [
        [{ text: 'const', ...styles.keyword }, { text: ' a = 1;' }],
        [],
        [{ text: 'let', ...styles.keyword }, { text: ' b' }],
      ],
    },
    {
      title: 'keeps the style of a token spanning several lines',
      input: '/* a\nb */',
      expected: [
        [{ text: '/* a', ...styles.comment }],
        [{ text: 'b */', ...styles.comment }],
      ],
    },
    {
      title: 'gives an unmapped scope the style of its parent',
      input: '"a\\n"',
      expected: [[{ text: '"a\\n"', ...styles.string }]],
    },
  ])('$title', ({ input, expected }) => {
    const actual = highlightCode(input, 'js', styleOf);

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

  it('gives comments, branches, directories and files of a tree distinct styles', () => {
    const treeStyles = {
      comment: { color: '#111111' },
      branch: { color: '#222222' },
      dir: { color: '#333333' },
      file: { color: '#444444' },
    };
    const code = 'src/\n├── main.js # Entry\n└── lib/';

    const actual = highlightCode(code, 'tree', (scope) => treeStyles[scope]);

    expect(actual).toEqual([
      [{ text: 'src/', ...treeStyles.dir }],
      [
        { text: '├──', ...treeStyles.branch },
        { text: ' ' },
        { text: 'main.js', ...treeStyles.file },
        { text: ' ' },
        { text: '# Entry', ...treeStyles.comment },
      ],
      [
        { text: '└──', ...treeStyles.branch },
        { text: ' ' },
        { text: 'lib/', ...treeStyles.dir },
      ],
    ]);
  });
});
