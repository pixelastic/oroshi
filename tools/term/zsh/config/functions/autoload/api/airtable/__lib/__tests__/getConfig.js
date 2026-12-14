import { firostError } from 'firost';
import { __, getConfig } from '../getConfig.js';

describe('getConfig', () => {
  beforeEach(() => {
    vi.spyOn(__, 'getApiAccess').mockImplementation((access) => ({
      baseUrl: access.upstream,
      key: `${access.secret}-key`,
    }));
  });
  afterEach(() => {
    __.account = null;
  });

  it.each([
    {
      title: 'default account',
      account: null,
      options: undefined,
      expected: {
        baseUrl: 'https://api.airtable.com',
        key: 'AIRTABLE_TOKEN-key',
      },
    },
    {
      title: 'named account',
      account: 'perso',
      options: undefined,
      expected: {
        baseUrl: 'https://api.airtable.com',
        key: 'AIRTABLE_TOKEN_PERSO-key',
      },
    },
    {
      title: 'default account, content host',
      account: null,
      options: { content: true },
      expected: {
        baseUrl: 'https://content.airtable.com',
        key: 'AIRTABLE_TOKEN-key',
      },
    },
    {
      title: 'named account, content host',
      account: 'perso',
      options: { content: true },
      expected: {
        baseUrl: 'https://content.airtable.com',
        key: 'AIRTABLE_TOKEN_PERSO-key',
      },
    },
  ])(
    'returns the base URL and the key of the $title',
    async ({ account, options, expected }) => {
      __.account = account;

      const actual = await getConfig(options);

      expect(actual).toEqual(expected);
    },
  );

  it('lets the error of getApiAccess through when the secret is missing', async () => {
    __.getApiAccess.mockImplementation(() => {
      throw firostError(
        'API_ACCESS_SECRET_FAILED',
        'Unknown secret AIRTABLE_TOKEN',
      );
    });

    let actual = null;
    try {
      await getConfig();
    } catch (error) {
      actual = error;
    }

    expect(actual).toHaveProperty('code', 'API_ACCESS_SECRET_FAILED');
    expect(actual).toHaveProperty('message', 'Unknown secret AIRTABLE_TOKEN');
  });
});
