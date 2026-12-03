import { __, connectionListRaw } from '../connectionListRaw.js';

describe('connectionListRaw', () => {
  beforeEach(() => {
    vi.spyOn(__, 'connectionSearch').mockReturnValue({
      results: [
        {
          id: 925,
          name: 'Airtable perso',
          accountLabel: 'Airtable',
          expire: '2027-01-01T00:00:00.000Z',
          scenarioIds: [11, 12],
          theme: '#fccd48',
        },
        {
          id: 926,
          name: 'Slack',
          accountLabel: 'Slack',
          expire: null,
          scenarioIds: [],
          theme: '#2c0058',
        },
      ],
      hasMore: false,
    });
    vi.spyOn(console, 'error').mockReturnValue();
  });

  it('searches with the flags it received', async () => {
    await connectionListRaw({ query: 'air', limit: 10 });

    expect(__.connectionSearch).toHaveBeenCalledWith({
      query: 'air',
      limit: 10,
    });
  });

  it('prints one line per Connection, with the Scenario IDs separated by ▯ and the theme last', async () => {
    const actual = await connectionListRaw({});

    expect(actual).toEqual(
      '925▮Airtable perso▮Airtable▮2027-01-01T00:00:00.000Z▮11▯12▮#fccd48\n926▮Slack▮Slack▮▮▮#2c0058',
    );
  });

  it('prints an empty line for no Connection', async () => {
    __.connectionSearch.mockReturnValue({ results: [], hasMore: false });

    const actual = await connectionListRaw({});

    expect(actual).toEqual('');
  });

  it('warns that more results exist, and still prints the lines', async () => {
    __.connectionSearch.mockReturnValue({
      results: [{ id: 925, name: 'Sync' }],
      hasMore: true,
    });

    const actual = await connectionListRaw({});

    expect(console.error).toHaveBeenCalledWith(
      'More results exist, raise --limit',
    );
    expect(actual).toEqual('925▮Sync▮▮▮▮');
  });

  it('does not warn when no more results exist', async () => {
    await connectionListRaw({});

    expect(console.error).not.toHaveBeenCalled();
  });
});
