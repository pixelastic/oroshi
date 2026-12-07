import { _ } from 'golgoth';
import { __, webhookSearch } from '../webhookSearch.js';

describe('webhookSearch', () => {
  beforeEach(() => {
    vi.spyOn(__, 'getConfig').mockReturnValue({
      key: 'secret-key',
      teamId: '42',
      baseUrl: 'https://eu2.make.com',
    });
    vi.spyOn(__, 'callApi').mockReturnValue({
      hooks: [
        { id: 1, name: 'Sync one', teamId: 42, typeName: 'gateway-webhook' },
        { id: 2, name: 'Other', teamId: 42, typeName: 'gateway-webhook' },
      ],
    });
    vi.spyOn(__, 'formatWebhook').mockImplementation((webhook) => ({
      id: webhook.id,
      formatted: true,
    }));
  });

  it('reads the hooks of the team, that carry their Scenario', async () => {
    await webhookSearch();

    expect(__.callApi).toHaveBeenCalledWith('hooks', {
      query: expect.any(Object),
    });
  });

  it('asks the API for the Webhooks of the team', async () => {
    await webhookSearch();

    const { query } = __.callApi.mock.calls[0][1];
    expect(query).toHaveProperty('teamId', '42');
    expect(query).toHaveProperty('typeName', 'gateway-webhook');
  });

  it('never sends the text to the API', async () => {
    await webhookSearch({ query: 'sync' });

    const { query } = __.callApi.mock.calls[0][1];
    expect(query).not.toHaveProperty('name');
  });

  it.each([
    { title: 'a part of the name', input: { query: 'sync' }, expected: [1] },
    { title: 'any case', input: { query: 'OTHER' }, expected: [2] },
    { title: 'no match', input: { query: 'nothing' }, expected: [] },
    { title: 'every Webhook without text', input: {}, expected: [1, 2] },
  ])('filters the names on $title', async ({ input, expected }) => {
    const actual = await webhookSearch(input);

    expect(_.map(actual.results, 'id')).toEqual(expected);
  });

  it('asks for all the Webhooks, whatever the limit', async () => {
    await webhookSearch({ limit: 1 });

    const { query } = __.callApi.mock.calls[0][1];
    expect(query).toHaveProperty(['pg[limit]'], 10000);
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
      hooks: [
        { id: 1, name: 'a', teamId: 42, typeName: 'gateway-webhook' },
        hook,
      ],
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
