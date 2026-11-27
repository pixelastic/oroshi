import { __, deckMove } from '../deckMove.js';

describe('deckMove', () => {
  const file = { id: 'deckA', name: 'Roadmap', modifiedTime: '2026-01-01' };

  beforeEach(() => {
    vi.spyOn(__, 'callApi').mockImplementation((path, options) => {
      const isParentsRead = options.query.fields === 'parents';
      return isParentsRead ? { parents: ['folderOld'] } : file;
    });
    vi.spyOn(__, 'formatDeckFile').mockReturnValue({ deckId: 'formatted' });
  });

  it('adds the new parent and removes the old one', async () => {
    await deckMove({ deckId: 'deckA', directory: 'folderNew' });

    expect(__.callApi).toHaveBeenLastCalledWith('files/deckA', {
      baseUrl: 'https://www.googleapis.com/drive/v3',
      method: 'PATCH',
      query: {
        addParents: 'folderNew',
        removeParents: 'folderOld',
        fields: 'id,name,modifiedTime',
        supportsAllDrives: true,
      },
    });
  });

  it('reads the current parents of the Deck first', async () => {
    await deckMove({ deckId: 'deckA', directory: 'folderNew' });

    expect(__.callApi).toHaveBeenCalledTimes(2);
    expect(__.callApi).toHaveBeenNthCalledWith(1, 'files/deckA', {
      baseUrl: 'https://www.googleapis.com/drive/v3',
      query: { fields: 'parents', supportsAllDrives: true },
    });
  });

  it('removes every old parent', async () => {
    __.callApi.mockImplementation((path, options) =>
      options.query.fields === 'parents'
        ? { parents: ['folderOld', 'folderOther'] }
        : file,
    );

    await deckMove({ deckId: 'deckA', directory: 'folderNew' });

    const { query } = __.callApi.mock.lastCall[1];
    expect(query).toHaveProperty('removeParents', 'folderOld,folderOther');
  });

  it('does not remove a parent when the Deck has none', async () => {
    __.callApi.mockImplementation((path, options) =>
      options.query.fields === 'parents' ? {} : file,
    );

    await deckMove({ deckId: 'deckA', directory: 'folderNew' });

    const { query } = __.callApi.mock.lastCall[1];
    expect(query).not.toHaveProperty('removeParents');
  });

  it('accepts the URLs of the Deck and of the folder', async () => {
    await deckMove({
      deckId: 'https://docs.google.com/presentation/d/deckA/edit',
      directory: 'https://drive.google.com/drive/folders/folderNew?usp=sharing',
    });

    expect(__.callApi).toHaveBeenLastCalledWith(
      'files/deckA',
      expect.objectContaining({
        query: expect.objectContaining({ addParents: 'folderNew' }),
      }),
    );
  });

  it('returns the Deck, formatted', async () => {
    const actual = await deckMove({
      deckId: 'deckA',
      directory: 'folderNew',
    });

    expect(__.formatDeckFile).toHaveBeenCalledWith(file);
    expect(actual).toEqual({ deckId: 'formatted' });
  });

  it.each([
    {
      title: 'no Deck',
      options: { directory: 'folderNew' },
      code: 'GSLIDE_DECK_ID_MISSING',
    },
    {
      title: 'no folder',
      options: { deckId: 'deckA' },
      code: 'GSLIDE_MISSING_ARGUMENT',
    },
  ])('throws $code with $title', async ({ options, code }) => {
    let actual = null;
    try {
      await deckMove(options);
    } catch (error) {
      actual = error;
    }

    expect(actual).toHaveProperty('code', code);
    expect(__.callApi).not.toHaveBeenCalled();
  });
});
