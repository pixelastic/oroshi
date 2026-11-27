import { __, deckRename } from '../deckRename.js';

describe('deckRename', () => {
  const file = { id: 'deckA', name: 'New', modifiedTime: '2026-01-01' };

  beforeEach(() => {
    vi.spyOn(__, 'callApi').mockReturnValue(file);
    vi.spyOn(__, 'formatDeckFile').mockReturnValue({ deckId: 'formatted' });
  });

  it('sends the new title as the name of the Drive file', async () => {
    await deckRename({ deckId: 'deckA', title: 'New' });

    expect(__.callApi).toHaveBeenCalledTimes(1);
    expect(__.callApi).toHaveBeenCalledWith('files/deckA', {
      baseUrl: 'https://www.googleapis.com/drive/v3',
      method: 'PATCH',
      query: { fields: 'id,name,modifiedTime', supportsAllDrives: true },
      body: { name: 'New' },
    });
  });

  it('accepts the URL of the Deck', async () => {
    await deckRename({
      deckId: 'https://docs.google.com/presentation/d/deckA/edit#slide=id.p',
      title: 'New',
    });

    expect(__.callApi).toHaveBeenCalledWith('files/deckA', expect.anything());
  });

  it('returns the Deck, formatted', async () => {
    const actual = await deckRename({ deckId: 'deckA', title: 'New' });

    expect(__.formatDeckFile).toHaveBeenCalledWith(file);
    expect(actual).toEqual({ deckId: 'formatted' });
  });

  it.each([
    {
      title: 'no Deck',
      options: { title: 'New' },
      code: 'GSLIDE_DECK_ID_MISSING',
    },
    {
      title: 'no title',
      options: { deckId: 'deckA' },
      code: 'GSLIDE_MISSING_ARGUMENT',
    },
    {
      title: 'an empty title',
      options: { deckId: 'deckA', title: '' },
      code: 'GSLIDE_MISSING_ARGUMENT',
    },
  ])('throws $code with $title', async ({ options, code }) => {
    let actual = null;
    try {
      await deckRename(options);
    } catch (error) {
      actual = error;
    }

    expect(actual).toHaveProperty('code', code);
    expect(__.callApi).not.toHaveBeenCalled();
  });
});
