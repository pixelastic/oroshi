import { __, slideDelete } from '../slideDelete.js';

describe('slideDelete', () => {
  beforeEach(() => {
    vi.spyOn(__, 'readSlideIds').mockReturnValue(['p', 'g1', 'g2']);
    vi.spyOn(__, 'callApi').mockReturnValue({});
  });

  it('sends deleteObject for the selected Slide', async () => {
    await slideDelete({ deckId: 'deckA', slideIndex: 2 });

    expect(__.callApi).toHaveBeenCalledWith('presentations/deckA:batchUpdate', {
      method: 'POST',
      body: { requests: [{ deleteObject: { objectId: 'g1' } }] },
    });
  });

  it('selects the Slide by id', async () => {
    await slideDelete({ deckId: 'deckA', slideId: 'g2' });

    const { body } = __.callApi.mock.lastCall[1];
    expect(body).toHaveProperty('requests.0.deleteObject', { objectId: 'g2' });
  });

  it('selects the Slide from the URL of the Deck', async () => {
    await slideDelete({
      deckId: 'https://docs.google.com/presentation/d/deckA/edit#slide=id.p',
    });

    expect(__.readSlideIds).toHaveBeenCalledWith('deckA');
    const { body } = __.callApi.mock.lastCall[1];
    expect(body).toHaveProperty('requests.0.deleteObject', { objectId: 'p' });
  });

  it('prints the slideId of the deleted Slide', async () => {
    const actual = await slideDelete({ deckId: 'deckA', slideIndex: 3 });

    expect(actual).toEqual({ slideId: 'g2' });
  });

  it('does not delete anything when no Slide is selected', async () => {
    let actual = null;
    try {
      await slideDelete({ deckId: 'deckA' });
    } catch (error) {
      actual = error;
    }

    expect(actual).toHaveProperty('code', 'GSLIDE_SLIDE_NOT_SELECTED');
    expect(__.callApi).not.toHaveBeenCalled();
  });

  it('throws GSLIDE_DECK_ID_MISSING without a deck', async () => {
    let actual = null;
    try {
      await slideDelete({ slideIndex: 1 });
    } catch (error) {
      actual = error;
    }

    expect(actual).toHaveProperty('code', 'GSLIDE_DECK_ID_MISSING');
    expect(__.callApi).not.toHaveBeenCalled();
  });
});
