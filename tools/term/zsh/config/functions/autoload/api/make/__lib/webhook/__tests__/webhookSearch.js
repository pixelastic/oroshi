import { __, webhookSearch } from '../webhookSearch.js';

describe('webhookSearch', () => {
  beforeEach(() => {
    vi.spyOn(__, 'getConfig').mockReturnValue({
      key: 'secret-key',
      teamId: '42',
      organizationId: '7',
      zone: 'eu2',
    });
    vi.spyOn(__, 'callApi').mockReturnValue({
      hooks: [
        { id: 1, teamId: 42, typeName: 'gateway-webhook' },
        { id: 2, teamId: 42, typeName: 'gateway-webhook' },
      ],
    });
    vi.spyOn(__, 'formatWebhook').mockImplementation((webhook) => ({
      id: webhook.id,
      formatted: true,
    }));
  });

  it('reads the hooks of the organization of the configuration', async () => {
    await webhookSearch({ query: 'sync' });

    expect(__.callApi).toHaveBeenCalledWith('organizations/7/hooks', {
      query: expect.any(Object),
    });
  });

  it('asks the API for the Webhooks of the team', async () => {
    await webhookSearch();

    const { query } = __.callApi.mock.calls[0][1];
    expect(query).toHaveProperty('teamId', '42');
    expect(query).toHaveProperty('typeName', 'gateway-webhook');
  });

  it.each([
    {
      title: 'the text as name',
      input: { query: 'sync' },
      key: 'name',
      expected: 'sync',
    },
    {
      title: 'no name without text',
      input: {},
      key: 'name',
      expected: undefined,
    },
  ])('sends $title', async ({ input, key, expected }) => {
    await webhookSearch(input);

    const { query } = __.callApi.mock.calls[0][1];
    expect(query).toHaveProperty(key, expected);
  });

  it.each([
    {
      title: 'the limit plus one as pg[limit]',
      input: { limit: 10 },
      expected: 11,
    },
    { title: '26 by default', input: {}, expected: 26 },
    { title: '10 000 at most', input: { limit: 50000 }, expected: 10000 },
  ])('sends $title', async ({ input, expected }) => {
    await webhookSearch({ query: 'sync', ...input });

    const { query } = __.callApi.mock.calls[0][1];
    expect(query).toHaveProperty(['pg[limit]'], expected);
    expect(query).toHaveProperty(['pg[offset]'], 0);
  });

  it.each([
    {
      title: 'the hooks of other teams',
      hook: { id: 2, teamId: 99, typeName: 'gateway-webhook' },
    },
    {
      title: 'the hooks that are not webhooks',
      hook: { id: 2, teamId: 42, typeName: 'gateway-mailhook' },
    },
  ])('drops $title', async ({ hook }) => {
    __.callApi.mockReturnValue({
      hooks: [{ id: 1, teamId: 42, typeName: 'gateway-webhook' }, hook],
    });

    const actual = await webhookSearch();

    expect(actual).toHaveProperty('results', [{ id: 1, formatted: true }]);
  });

  it.each([
    {
      title: 'all Webhooks, with hasMore false when all arrived',
      input: {},
      expected: {
        results: [
          { id: 1, formatted: true },
          { id: 2, formatted: true },
        ],
        hasMore: false,
      },
    },
    {
      title: 'no more than the limit, with hasMore true when more exist',
      input: { limit: 1 },
      expected: { results: [{ id: 1, formatted: true }], hasMore: true },
    },
  ])('returns $title', async ({ input, expected }) => {
    const actual = await webhookSearch(input);

    expect(actual).toEqual(expected);
  });
});
