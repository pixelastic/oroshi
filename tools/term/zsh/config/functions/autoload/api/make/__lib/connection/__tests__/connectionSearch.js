import { __, connectionSearch } from '../connectionSearch.js';

describe('connectionSearch', () => {
  beforeEach(() => {
    vi.spyOn(__, 'getConfig').mockReturnValue({
      key: 'secret-key',
      teamId: '42',
      baseUrl: 'https://eu2.make.com',
    });
    vi.spyOn(__, 'callApi').mockReturnValue({
      connections: [
        { id: 1, teamId: 42, name: 'Airtable perso' },
        { id: 2, teamId: 42, name: 'Slack Algolia' },
        { id: 3, teamId: 42, name: 'airtable work' },
      ],
    });
    vi.spyOn(__, 'formatConnection').mockImplementation((connection) => ({
      id: connection.id,
      formatted: true,
    }));
  });

  it('reads the connections of the team with one request', async () => {
    await connectionSearch();

    expect(__.callApi).toHaveBeenCalledTimes(1);
    expect(__.callApi).toHaveBeenCalledWith('connections', {
      query: { teamId: '42' },
    });
  });

  it.each([
    {
      title: 'matches the name, case-insensitive',
      query: 'AIRTABLE',
      ids: [1, 3],
    },
    { title: 'matches a part of the name', query: 'algolia', ids: [2] },
    { title: 'matches nothing', query: 'zzz', ids: [] },
    { title: 'returns all without text', query: undefined, ids: [1, 2, 3] },
  ])('$title', async ({ query, ids }) => {
    const { results } = await connectionSearch({ query });

    expect(results).toEqual(ids.map((id) => ({ id, formatted: true })));
  });

  it('drops the connections of other teams', async () => {
    __.callApi.mockReturnValue({
      connections: [
        { id: 1, teamId: 42, name: 'Mine' },
        { id: 2, teamId: 99, name: 'Theirs' },
      ],
    });

    const { results } = await connectionSearch();

    expect(results).toEqual([{ id: 1, formatted: true }]);
  });

  it.each([
    {
      title: 'hasMore false when all arrived',
      input: {},
      expected: { count: 3, hasMore: false },
    },
    {
      title: 'hasMore true when the limit is lower than the total',
      input: { limit: 2 },
      expected: { count: 2, hasMore: true },
    },
    {
      title: 'hasMore false when the limit equals the total',
      input: { limit: 3 },
      expected: { count: 3, hasMore: false },
    },
  ])('returns $title', async ({ input, expected }) => {
    const { results, hasMore } = await connectionSearch(input);

    expect(results).toHaveLength(expected.count);
    expect(hasMore).toEqual(expected.hasMore);
  });
});
