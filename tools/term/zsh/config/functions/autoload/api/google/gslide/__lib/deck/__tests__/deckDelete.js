import { __, deckDelete } from '../deckDelete.js';

describe('deckDelete', () => {
  const file = { id: 'deckA', name: 'Roadmap', trashed: true };

  beforeEach(() => {
    vi.spyOn(__, 'callApi').mockReturnValue(file);
    vi.spyOn(__, 'formatDeckFile').mockReturnValue({ deckId: 'formatted' });
  });

  it('sends trashed: true to the Drive file of the given id', async () => {
    await deckDelete({ deckId: 'deckA' });

    expect(__.callApi).toHaveBeenCalledWith('files/deckA', {
      baseUrl: 'https://www.googleapis.com/drive/v3',
      method: 'PATCH',
      query: {
        fields: 'id,name,modifiedTime,trashed',
        supportsAllDrives: true,
      },
      body: { trashed: true },
    });
  });

  it('never calls the Drive delete endpoint', async () => {
    await deckDelete({ deckId: 'deckA' });

    expect(__.callApi).toHaveBeenCalledTimes(1);
    expect(__.callApi.mock.calls[0][1]).not.toHaveProperty('method', 'DELETE');
  });

  it('extracts the id from a Deck URL', async () => {
    await deckDelete({
      deckId: 'https://docs.google.com/presentation/d/deckA/edit#slide=id.p',
    });

    expect(__).toHaveProperty('callApi.mock.calls.0.0', 'files/deckA');
  });

  it('throws when no Deck is given', async () => {
    let actual = null;
    try {
      await deckDelete({});
    } catch (error) {
      actual = error;
    }

    expect(actual).toHaveProperty('code', 'GSLIDE_DECK_ID_MISSING');
    expect(__.callApi).not.toHaveBeenCalled();
  });

  it('returns the Deck, formatted, with trashed: true', async () => {
    const actual = await deckDelete({ deckId: 'deckA' });

    expect(__.formatDeckFile).toHaveBeenCalledWith(file);
    expect(actual).toEqual({ deckId: 'formatted', trashed: true });
  });
});
