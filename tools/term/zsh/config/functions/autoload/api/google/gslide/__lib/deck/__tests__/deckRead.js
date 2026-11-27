import { __, deckRead } from '../deckRead.js';

describe('deckRead', () => {
  const response = { presentationId: 'deckA' };

  beforeEach(() => {
    vi.spyOn(__, 'callApi').mockReturnValue(response);
    vi.spyOn(__, 'buildDeckFields').mockReturnValue('mask');
    vi.spyOn(__, 'formatDeck').mockReturnValue({ deckId: 'formatted' });
  });

  it('calls the API once, with the fields mask', async () => {
    await deckRead({ deckId: 'deckA' });

    expect(__.callApi).toHaveBeenCalledTimes(1);
    expect(__.callApi).toHaveBeenCalledWith('presentations/deckA', {
      query: { fields: 'mask' },
    });
  });

  it('accepts the URL of the deck', async () => {
    await deckRead({
      deckId: 'https://docs.google.com/presentation/d/deckA/edit#slide=id.p',
    });

    expect(__.callApi).toHaveBeenCalledWith(
      'presentations/deckA',
      expect.anything(),
    );
  });

  it('returns the response of the API, formatted', async () => {
    const actual = await deckRead({ deckId: 'deckA' });

    expect(__.formatDeck).toHaveBeenCalledWith(response);
    expect(actual).toEqual({ deckId: 'formatted' });
  });

  it('throws GSLIDE_DECK_ID_MISSING without a deck', async () => {
    let actual = null;
    try {
      await deckRead({});
    } catch (error) {
      actual = error;
    }

    expect(actual).toHaveProperty('code', 'GSLIDE_DECK_ID_MISSING');
    expect(__.callApi).not.toHaveBeenCalled();
  });
});
