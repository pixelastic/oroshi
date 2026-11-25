import { _ } from 'golgoth';
import { estimateTokens } from '../estimateTokens.js';

describe('estimateTokens', () => {
  const smallImage = { type: 'image', source: { data: _.repeat('A', 100) } };
  const bigImage = {
    type: 'image',
    source: { data: _.repeat('A', 4_000_000) },
  };

  it.each([
    { title: 'text', input: _.repeat('x', 400), expected: 100 },
    { title: 'text rounded up', input: _.repeat('x', 401), expected: 101 },
    { title: 'empty text', input: '', expected: 0 },
    {
      title: 'text blocks',
      input: [
        { type: 'text', text: _.repeat('x', 40) },
        { type: 'text', text: _.repeat('x', 80) },
      ],
      expected: 30,
    },
    { title: 'small image', input: [smallImage], expected: 1500 },
    { title: 'big image', input: [bigImage], expected: 1500 },
    {
      title: 'document',
      input: [{ type: 'document', source: { data: _.repeat('A', 9999) } }],
      expected: 1500,
    },
    {
      title: 'text and image',
      input: [{ type: 'text', text: _.repeat('x', 40) }, bigImage],
      expected: 1510,
    },
  ])('$title', ({ input, expected }) => {
    const actual = estimateTokens(input);
    expect(actual).toEqual(expected);
  });
});
