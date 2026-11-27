import { __, slideListRaw } from '../slideListRaw.js';

describe('slideListRaw', () => {
  beforeEach(() => {
    vi.spyOn(__, 'deckRead').mockReturnValue({
      deckId: 'deckA',
      title: 'My Deck',
      slides: [
        { slideId: 'p', slideIndex: 1, isSkipped: false, title: 'Welcome' },
        { slideId: 'g1', slideIndex: 2, isSkipped: true, title: '' },
        { slideId: 'g2', slideIndex: 3, isSkipped: false, title: 'A▮B\nC' },
      ],
    });
  });

  it('reads the Deck from its URL or ID', async () => {
    await slideListRaw({ deckId: 'deckA' });

    expect(__.deckRead).toHaveBeenCalledWith({ deckId: 'deckA' });
  });

  it('returns one line per Slide, in order, with the documented fields', async () => {
    const actual = await slideListRaw({ deckId: 'deckA' });

    expect(actual).toEqual(
      ['p▮1▮Welcome▮false', 'g1▮2▮▮true', 'g2▮3▮AB C▮false'].join('\n'),
    );
  });

  it('returns an empty string when the Deck has no Slide', async () => {
    __.deckRead.mockReturnValue({ slides: [] });

    const actual = await slideListRaw({ deckId: 'deckA' });

    expect(actual).toEqual('');
  });
});
