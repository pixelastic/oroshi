import { slugify } from '../slugify.js';

describe('slugify', () => {
  it.each([
    { input: 'Hello World', expected: 'hello-world' },
    { input: 'Café & Résumé', expected: 'cafe-resume' },
    { input: '  Spaces  Everywhere  ', expected: 'spaces-everywhere' },
    {
      input: 'Monolithic vs. Distributed Agents: How to Choose',
      expected: 'monolithic-vs-distributed-agents-how-to-choose',
    },
  ])('$input -> $expected', ({ input, expected }) => {
    expect(slugify(input)).toEqual(expected);
  });
});
