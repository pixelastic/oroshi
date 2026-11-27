import { __, readSlideIds } from '../readSlideIds.js';

describe('readSlideIds', () => {
  beforeEach(() => {
    vi.spyOn(__, 'callApi').mockReturnValue({
      slides: [{ objectId: 'p' }, { objectId: 'g1' }],
    });
  });

  it('reads the ids of the Slides with a light mask', async () => {
    await readSlideIds('deckA');

    expect(__.callApi).toHaveBeenCalledWith('presentations/deckA', {
      query: { fields: 'slides.objectId' },
    });
  });

  it('returns the ids in order', async () => {
    const actual = await readSlideIds('deckA');

    expect(actual).toEqual(['p', 'g1']);
  });

  it('returns an empty list for a Deck without Slides', async () => {
    __.callApi.mockReturnValue({});

    const actual = await readSlideIds('deckA');

    expect(actual).toEqual([]);
  });
});
