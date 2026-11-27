import { __, slideCreate } from '../slideCreate.js';

describe('slideCreate', () => {
  beforeEach(() => {
    vi.spyOn(__, 'readSlideIds').mockReturnValue(['p', 'g1', 'g2']);
    vi.spyOn(__, 'callApi').mockReturnValue({
      replies: [{ createSlide: { objectId: 'new' } }],
    });
    vi.spyOn(__, 'slideRead').mockReturnValue({ slideId: 'new' });
  });

  it.each([
    { title: 'at the end by default', slideIndex: undefined, expected: 3 },
    { title: 'at the first position', slideIndex: 1, expected: 0 },
    { title: 'at the given index', slideIndex: 2, expected: 1 },
    { title: 'at the given index as a string', slideIndex: '2', expected: 1 },
    { title: 'after the last Slide', slideIndex: 4, expected: 3 },
  ])('inserts $title', async ({ slideIndex, expected }) => {
    await slideCreate({ deckId: 'deckA', slideIndex });

    expect(__.callApi).toHaveBeenCalledWith('presentations/deckA:batchUpdate', {
      method: 'POST',
      body: {
        requests: [
          {
            createSlide: {
              insertionIndex: expected,
              slideLayoutReference: { predefinedLayout: 'BLANK' },
            },
          },
        ],
      },
    });
  });

  it('inserts at the start of an empty Deck', async () => {
    __.readSlideIds.mockReturnValue([]);

    await slideCreate({ deckId: 'deckA' });

    const { body } = __.callApi.mock.lastCall[1];
    expect(body.requests[0].createSlide).toHaveProperty('insertionIndex', 0);
  });

  it('accepts the URL of the Deck', async () => {
    await slideCreate({
      deckId: 'https://docs.google.com/presentation/d/deckA/edit',
    });

    expect(__.readSlideIds).toHaveBeenCalledWith('deckA');
    expect(__.callApi).toHaveBeenCalledWith(
      'presentations/deckA:batchUpdate',
      expect.anything(),
    );
  });

  it('reads the new Slide like slide-read', async () => {
    const actual = await slideCreate({ deckId: 'deckA' });

    expect(__.slideRead).toHaveBeenCalledWith({
      deckId: 'deckA',
      slideId: 'new',
    });
    expect(actual).toEqual({ slideId: 'new' });
  });

  it.each([
    { title: 'zero', slideIndex: 0 },
    { title: 'beyond the end', slideIndex: 5 },
    { title: 'not an integer', slideIndex: 'two' },
  ])('throws when the index is $title', async ({ slideIndex }) => {
    let actual = null;
    try {
      await slideCreate({ deckId: 'deckA', slideIndex });
    } catch (error) {
      actual = error;
    }

    expect(actual).toHaveProperty('code', 'GSLIDE_SLIDE_INDEX_OUT_OF_RANGE');
    expect(__.callApi).not.toHaveBeenCalled();
  });

  it('throws GSLIDE_DECK_ID_MISSING without a deck', async () => {
    let actual = null;
    try {
      await slideCreate({});
    } catch (error) {
      actual = error;
    }

    expect(actual).toHaveProperty('code', 'GSLIDE_DECK_ID_MISSING');
    expect(__.callApi).not.toHaveBeenCalled();
  });
});
