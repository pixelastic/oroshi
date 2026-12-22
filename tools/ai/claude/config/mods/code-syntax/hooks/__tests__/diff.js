import { getDiffRows } from '../diff.js';

describe('getDiffRows', () => {
  const data = {
    scopeGroups: { keyword: 'Keyword', comment: 'Comment' },
    neovimSyntax: {
      default: { Keyword: { color: 'kw' }, Comment: { color: 'com' } },
    },
    colors: { kw: { hex: '#111111' }, com: { hex: '#222222' } },
  };
  const keyword = { text: 'const', color: '#111111' };
  const getOutput = (structuredPatch, filePath = '/repo/main.js') => ({
    filePath,
    structuredPatch,
  });

  it('numbers the rows with the old or new line, across hunks', () => {
    const input = getOutput([
      { oldStart: 3, newStart: 3, lines: [' a', '-b', '-c', '+d', ' e'] },
      { oldStart: 20, newStart: 19, lines: [' f', '+g', '+h', ' i'] },
    ]);

    const actual = getDiffRows(input, data);

    expect(actual.map(({ sign, number }) => `${sign}${number}`)).toEqual([
      ' 3',
      '-4',
      '-5',
      '+4',
      ' 5',
      ' 19',
      '+20',
      '+21',
      ' 22',
    ]);
  });

  it('highlights the old and the new side apart', () => {
    const input = getOutput([
      { oldStart: 1, newStart: 1, lines: ['-/*', '+const a', ' b'] },
    ]);

    const actual = getDiffRows(input, data);

    expect(actual[1]).toHaveProperty('tokens', [keyword, { text: ' a' }]);
    expect(actual[2]).toHaveProperty('tokens', [{ text: 'b' }]);
  });

  it('finds the language of a file without extension by its name', () => {
    const input = getOutput(
      [{ oldStart: 1, newStart: 1, lines: ['+FROM node'] }],
      '/repo/Dockerfile',
    );

    const actual = getDiffRows(input, data);

    expect(actual).toHaveProperty('0.tokens.0', {
      text: 'FROM',
      color: '#111111',
    });
  });

  it.each([
    {
      title: 'highlights the lines in the language of the file',
      filePath: '/repo/main.js',
      lines: ['-const a', '\\ No newline at end of file', '+\tconst b'],
      expected: [
        { number: 1, sign: '-', tokens: [keyword, { text: ' a' }] },
        {
          number: 1,
          sign: '+',
          tokens: [{ text: '    ' }, keyword, { text: ' b' }],
        },
      ],
    },
    {
      title: 'gives uncolored rows in an unknown language',
      filePath: '/repo/file.nope',
      lines: ['+\tconst a', ' '],
      expected: [
        { number: 1, sign: '+', tokens: [{ text: '    const a' }] },
        { number: 2, sign: ' ', tokens: [] },
      ],
    },
  ])('$title', ({ filePath, lines, expected }) => {
    const input = getOutput([{ oldStart: 1, newStart: 1, lines }], filePath);

    const actual = getDiffRows(input, data);

    expect(actual).toEqual(expected);
  });

  it('gives the rows of a created file, without a sign', () => {
    const input = {
      type: 'create',
      filePath: '/repo/main.js',
      content: 'const a\n\n',
      structuredPatch: [],
    };

    const actual = getDiffRows(input, data);

    expect(actual).toEqual([
      { number: 1, sign: ' ', tokens: [keyword, { text: ' a' }] },
      { number: 2, sign: ' ', tokens: [] },
    ]);
  });

  it.each([
    { title: 'no output', input: undefined },
    { title: 'error text', input: 'File not found' },
    { title: 'no patch', input: { filePath: '/a.js' } },
    { title: 'empty patch', input: { filePath: '/a.js', structuredPatch: [] } },
  ])('gives nothing: $title', ({ input }) => {
    const actual = getDiffRows(input, data);

    expect(actual).toBeUndefined();
  });
});
