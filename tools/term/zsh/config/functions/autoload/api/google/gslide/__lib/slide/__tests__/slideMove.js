import { __, slideMove } from '../slideMove.js';

describe('slideMove', () => {
  beforeEach(() => {
    vi.spyOn(__, 'readSlideIds').mockReturnValue(['a', 'b', 'c']);
    vi.spyOn(__, 'callApi').mockReturnValue({});
  });

  // The API counts the insertionIndex on the arrangement before the move
  it.each([
    { title: 'forward to the end', slideIndex: 1, to: 3, expected: 3 },
    { title: 'forward by one', slideIndex: 1, to: 2, expected: 2 },
    { title: 'backward to the start', slideIndex: 3, to: 1, expected: 0 },
    { title: 'backward by one', slideIndex: 3, to: 2, expected: 1 },
    { title: 'to its own position', slideIndex: 2, to: 2, expected: 1 },
  ])(
    'converts the 1-based target to 0-based, $title',
    async ({ slideIndex, to, expected }) => {
      await slideMove({ deckId: 'deckA', slideIndex, to });

      const slideId = ['a', 'b', 'c'][slideIndex - 1];
      expect(__.callApi).toHaveBeenCalledWith(
        'presentations/deckA:batchUpdate',
        {
          method: 'POST',
          body: {
            requests: [
              {
                updateSlidesPosition: {
                  slideObjectIds: [slideId],
                  insertionIndex: expected,
                },
              },
            ],
          },
        },
      );
    },
  );

  it('accepts the target as a string', async () => {
    await slideMove({ deckId: 'deckA', slideIndex: '1', to: '3' });

    const { body } = __.callApi.mock.lastCall[1];
    expect(body.requests[0].updateSlidesPosition).toHaveProperty(
      'insertionIndex',
      3,
    );
  });

  it('selects the Slide by id', async () => {
    await slideMove({ deckId: 'deckA', slideId: 'c', to: 1 });

    const { body } = __.callApi.mock.lastCall[1];
    expect(body).toHaveProperty(
      'requests.0.updateSlidesPosition.slideObjectIds',
      ['c'],
    );
  });

  it('prints the new slideIndex', async () => {
    const actual = await slideMove({ deckId: 'deckA', slideIndex: 1, to: 3 });

    expect(actual).toEqual({ slideId: 'a', slideIndex: 3 });
  });

  it.each([
    { title: 'zero', to: 0 },
    { title: 'beyond the last Slide', to: 4 },
    { title: 'not an integer', to: 'two' },
  ])('fails when the target is $title', async ({ to }) => {
    let actual = null;
    try {
      await slideMove({ deckId: 'deckA', slideIndex: 1, to });
    } catch (error) {
      actual = error;
    }

    expect(actual).toHaveProperty('code', 'GSLIDE_SLIDE_INDEX_OUT_OF_RANGE');
    expect(__.callApi).not.toHaveBeenCalled();
  });

  it('throws GSLIDE_MISSING_ARGUMENT without a target', async () => {
    let actual = null;
    try {
      await slideMove({ deckId: 'deckA', slideIndex: 1 });
    } catch (error) {
      actual = error;
    }

    expect(actual).toHaveProperty('code', 'GSLIDE_MISSING_ARGUMENT');
    expect(__.callApi).not.toHaveBeenCalled();
  });

  it('throws GSLIDE_DECK_ID_MISSING without a deck', async () => {
    let actual = null;
    try {
      await slideMove({ slideIndex: 1, to: 2 });
    } catch (error) {
      actual = error;
    }

    expect(actual).toHaveProperty('code', 'GSLIDE_DECK_ID_MISSING');
    expect(__.callApi).not.toHaveBeenCalled();
  });
});
