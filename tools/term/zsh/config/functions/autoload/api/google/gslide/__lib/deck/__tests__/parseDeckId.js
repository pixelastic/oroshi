import { parseDeckId } from '../parseDeckId.js';

describe('parseDeckId', () => {
  it.each([
    {
      title: 'extracts the ID of a Slides URL',
      input: 'https://docs.google.com/presentation/d/deckA/edit',
    },
    {
      title: 'extracts the ID of a Slides URL with a slide selected',
      input:
        'https://docs.google.com/presentation/d/deckA/edit#slide=id.g1a2b3',
    },
    {
      title: 'extracts the ID of a Slides URL with query parameters',
      input:
        'https://docs.google.com/presentation/d/deckA/edit?usp=sharing#slide=id.p',
    },
    {
      title: 'returns an ID unchanged',
      input: 'deckA',
    },
  ])('$title', ({ input }) => {
    const actual = parseDeckId(input);

    expect(actual).toEqual('deckA');
  });
});
