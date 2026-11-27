import { __, deckSearch } from '../deckSearch.js';

describe('deckSearch', () => {
  const MIME_CLAUSE = "mimeType = 'application/vnd.google-apps.presentation'";

  beforeEach(() => {
    vi.spyOn(__, 'callApi').mockReturnValue({ files: [] });
    vi.spyOn(__, 'formatDeckFile').mockImplementation((file) => ({
      deckId: file.id,
    }));
  });

  describe('Drive query', () => {
    it.each([
      {
        title: 'matches the title and the Slides MIME type',
        input: { query: 'Roadmap' },
        expected: `${MIME_CLAUSE} and trashed = false and name contains 'Roadmap'`,
      },
      {
        title: 'escapes quotes and backslashes of the title',
        input: { query: "Tim's \\ deck" },
        expected: `${MIME_CLAUSE} and trashed = false and name contains 'Tim\\'s \\\\ deck'`,
      },
      {
        title: 'matches every Deck without a query',
        input: {},
        expected: `${MIME_CLAUSE} and trashed = false`,
      },
    ])('$title', async ({ input, expected }) => {
      await deckSearch(input);

      expect(__.callApi).toHaveBeenCalledWith(
        'files',
        expect.objectContaining({
          baseUrl: 'https://www.googleapis.com/drive/v3',
          query: expect.objectContaining({ q: expected }),
        }),
      );
    });

    it('excludes trashed files', async () => {
      await deckSearch({ query: 'Roadmap' });

      const { query } = __.callApi.mock.calls[0][1];
      expect(query.q).toContain('trashed = false');
    });

    it('asks for the fields of the output only', async () => {
      await deckSearch({ query: 'Roadmap' });

      const { query } = __.callApi.mock.calls[0][1];
      expect(query).toHaveProperty(
        'fields',
        'nextPageToken,files(id,name,modifiedTime)',
      );
    });

    it('searches the whole Drive, shared drives included', async () => {
      await deckSearch({ query: 'Roadmap' });

      const { query } = __.callApi.mock.calls[0][1];
      expect(query).toMatchObject({
        corpora: 'allDrives',
        includeItemsFromAllDrives: true,
        supportsAllDrives: true,
      });
    });
  });

  describe('output', () => {
    it('returns each file passed through formatDeckFile', async () => {
      __.callApi.mockReturnValue({ files: [{ id: 'a' }, { id: 'b' }] });

      const actual = await deckSearch({ query: 'Roadmap' });

      expect(actual).toEqual([{ deckId: 'a' }, { deckId: 'b' }]);
    });

    it('returns an empty array without a match', async () => {
      __.callApi.mockReturnValue({});

      const actual = await deckSearch({ query: 'Nothing' });

      expect(actual).toEqual([]);
    });
  });

  describe('limit', () => {
    it('uses 25 as the default limit', async () => {
      await deckSearch({ query: 'Roadmap' });

      const { query } = __.callApi.mock.calls[0][1];
      expect(query).toHaveProperty('pageSize', 25);
    });

    it('accepts the limit as typed in a flag', async () => {
      await deckSearch({ query: 'Roadmap', limit: '10' });

      const { query } = __.callApi.mock.calls[0][1];
      expect(query).toHaveProperty('pageSize', 10);
    });

    it('caps the results to the limit', async () => {
      __.callApi.mockReturnValue({
        files: [{ id: 'a' }, { id: 'b' }, { id: 'c' }],
      });

      const actual = await deckSearch({ query: 'Roadmap', limit: 2 });

      expect(actual).toEqual([{ deckId: 'a' }, { deckId: 'b' }]);
    });

    it('reads the next page until the limit is reached', async () => {
      __.callApi
        .mockReturnValueOnce({ files: [{ id: 'a' }], nextPageToken: 'next' })
        .mockReturnValueOnce({ files: [{ id: 'b' }], nextPageToken: 'more' });

      const actual = await deckSearch({ query: 'Roadmap', limit: 2 });

      expect(__.callApi).toHaveBeenCalledTimes(2);
      expect(__.callApi.mock.calls[1][1].query).toMatchObject({
        pageToken: 'next',
        pageSize: 1,
      });
      expect(actual).toEqual([{ deckId: 'a' }, { deckId: 'b' }]);
    });

    it('stops when there is no next page', async () => {
      __.callApi.mockReturnValue({ files: [{ id: 'a' }] });

      await deckSearch({ query: 'Roadmap', limit: 5 });

      expect(__.callApi).toHaveBeenCalledTimes(1);
    });

    it.each([
      { title: 'zero', input: '0' },
      { title: 'negative', input: '-1' },
      { title: 'a decimal', input: '1.5' },
      { title: 'text', input: 'many' },
      { title: 'empty', input: '' },
    ])('throws GSLIDE_INVALID_ARGUMENT with $title', async ({ input }) => {
      let actual = null;
      try {
        await deckSearch({ query: 'Roadmap', limit: input });
      } catch (error) {
        actual = error;
      }

      expect(actual).toHaveProperty('code', 'GSLIDE_INVALID_ARGUMENT');
      expect(__.callApi).not.toHaveBeenCalled();
    });
  });
});
