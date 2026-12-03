import { __, connectionRead } from '../connectionRead.js';

describe('connectionRead', () => {
  beforeEach(() => {
    vi.spyOn(__, 'callApi').mockReturnValue({
      connection: {
        id: 123,
        name: 'raw',
        scopes: [
          { id: 'schema.bases:read', account: 'airtable2' },
          { id: 'profile', name: 'Profile', account: 'airtable2' },
        ],
      },
    });
    vi.spyOn(__, 'connectionSearch').mockReturnValue({
      results: [
        { id: 122, scenarioIds: [1] },
        { id: 123, scenarioIds: [7, 8] },
      ],
      hasMore: false,
    });
    vi.spyOn(__, 'formatConnection').mockImplementation((connection) => ({
      id: connection.id,
      formatted: true,
      scenarioIds: [],
    }));
  });

  it.each([
    { title: 'a number', input: 123 },
    { title: 'a string of digits', input: '123' },
  ])('reads the connection endpoint of $title', async ({ input }) => {
    await connectionRead({ id: input });

    expect(__.callApi).toHaveBeenCalledWith('connections/123');
  });

  it('returns the formatted connection, with its scopes (id and name)', async () => {
    const actual = await connectionRead({ id: '123' });

    expect(actual).toHaveProperty('formatted', true);
    expect(actual).toHaveProperty('scopes', [
      { id: 'schema.bases:read' },
      { id: 'profile', name: 'Profile' },
    ]);
  });

  it('takes the Scenario IDs from the list, as the endpoint gives none', async () => {
    const actual = await connectionRead({ id: '123' });

    expect(__.connectionSearch).toHaveBeenCalledWith({ limit: Infinity });
    expect(actual).toHaveProperty('scenarioIds', [7, 8]);
  });

  it('has no scopes for a connection without scope', async () => {
    __.callApi.mockReturnValue({ connection: { id: 123 } });

    const actual = await connectionRead({ id: '123' });

    expect(actual).toHaveProperty('scopes', []);
  });
});
