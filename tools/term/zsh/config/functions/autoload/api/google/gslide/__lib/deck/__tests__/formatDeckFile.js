import { formatDeckFile } from '../formatDeckFile.js';

describe('formatDeckFile', () => {
  it('formats a Drive file as a Deck summary', () => {
    const actual = formatDeckFile({
      id: 'deckA',
      name: 'Roadmap',
      modifiedTime: '2026-11-02T10:00:00.000Z',
    });

    expect(actual).toEqual({
      deckId: 'deckA',
      title: 'Roadmap',
      url: 'https://docs.google.com/presentation/d/deckA/edit',
      modifiedAt: '2026-11-02T10:00:00.000Z',
    });
  });

  it('titles an unnamed Deck as untitled', () => {
    const actual = formatDeckFile({ id: 'deckA', name: '' });

    expect(actual).toHaveProperty('title', 'untitled');
  });
});
