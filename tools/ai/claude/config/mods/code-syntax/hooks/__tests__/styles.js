import { getStyle } from '../styles.js';

describe('getStyle', () => {
  const data = {
    scopeGroups: {
      keyword: 'Keyword',
      title: 'Function',
      'title.class': 'Type',
      comment: 'Comment',
      number: 'Missing',
    },
    neovimSyntax: {
      default: {
        Keyword: { color: 'keyword', bold: true },
        Function: { color: 'function' },
        Type: { color: 'type' },
        Comment: { color: 'comment', italic: true },
      },
    },
    colors: {
      keyword: { hex: '#111111' },
      function: { hex: '#222222' },
      type: { hex: '#333333' },
      comment: { hex: '#444444' },
    },
  };

  it.each([
    { input: 'keyword', expected: { color: '#111111', bold: true } },
    { input: 'comment', expected: { color: '#444444', italic: true } },
    { input: 'title.class', expected: { color: '#333333' } },
    { input: 'title.function', expected: { color: '#222222' } },
    { input: 'string', expected: undefined },
    { input: 'number', expected: undefined },
    { input: 'language:xml', expected: undefined },
  ])('styles the scope $input', ({ input, expected }) => {
    const actual = getStyle(input, data);

    expect(actual).toEqual(expected);
  });
});
