import { __, slideRead } from '../slideRead.js';

describe('slideRead', () => {
  const page = { objectId: 'g1' };

  beforeEach(() => {
    vi.spyOn(__, 'callApi').mockImplementation((path) => {
      if (path === 'presentations/deckA') {
        return { slides: [{ objectId: 'p' }, { objectId: 'g1' }] };
      }
      return page;
    });
    vi.spyOn(__, 'buildSlideFields').mockReturnValue('mask');
    vi.spyOn(__, 'formatSlide').mockReturnValue({ slideId: 'formatted' });
  });

  it('lists the slide ids with a light mask, then reads the selected Slide', async () => {
    await slideRead({ deckId: 'deckA', slideIndex: 2 });

    expect(__.callApi).toHaveBeenCalledTimes(2);
    expect(__.callApi).toHaveBeenNthCalledWith(1, 'presentations/deckA', {
      query: { fields: 'slides.objectId' },
    });
    expect(__.callApi).toHaveBeenNthCalledWith(
      2,
      'presentations/deckA/pages/g1',
      { query: { fields: 'mask' } },
    );
  });

  it('selects the Slide from the URL of the Deck', async () => {
    await slideRead({
      deckId: 'https://docs.google.com/presentation/d/deckA/edit#slide=id.p',
    });

    expect(__.callApi).toHaveBeenLastCalledWith(
      'presentations/deckA/pages/p',
      expect.anything(),
    );
  });

  it('formats the Slide with its 1-based index', async () => {
    const actual = await slideRead({ deckId: 'deckA', slideId: 'g1' });

    expect(__.formatSlide).toHaveBeenCalledWith(page, { slideIndex: 2 });
    expect(actual).toEqual({ slideId: 'formatted' });
  });

  it('throws GSLIDE_DECK_ID_MISSING without a deck', async () => {
    let actual = null;
    try {
      await slideRead({ slideIndex: 1 });
    } catch (error) {
      actual = error;
    }

    expect(actual).toHaveProperty('code', 'GSLIDE_DECK_ID_MISSING');
    expect(__.callApi).not.toHaveBeenCalled();
  });

  it('does not read the Slide when none is selected', async () => {
    let actual = null;
    try {
      await slideRead({ deckId: 'deckA' });
    } catch (error) {
      actual = error;
    }

    expect(actual).toHaveProperty('code', 'GSLIDE_SLIDE_NOT_SELECTED');
    expect(__.callApi).toHaveBeenCalledTimes(1);
  });
});
