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
      input: null,
      expected: {
        baseUrl: 'https://api.notion.com',
        key: 'NOTION_TOKEN-key',
      },
    },
    {
      title: 'named account',
      input: 'perso',
      expected: {
        baseUrl: 'https://api.notion.com',
        key: 'NOTION_TOKEN_PERSO-key',
      },
    },
  ])(
    'returns the base URL and the key of the $title',
    async ({ input, expected }) => {
      __.account = input;

      const actual = await getConfig();

      expect(actual).toEqual(expected);
    },
  );

  it('lets the error of getApiAccess through when the secret is missing', async () => {
    __.getApiAccess.mockImplementation(() => {
      throw firostError(
        'API_ACCESS_SECRET_FAILED',
        'Unknown secret NOTION_TOKEN',
      );
    });

    let actual = null;
    try {
      await getConfig();
    } catch (error) {
      actual = error;
    }

    expect(actual).toHaveProperty('code', 'API_ACCESS_SECRET_FAILED');
    expect(actual).toHaveProperty('message', 'Unknown secret NOTION_TOKEN');
  });
});
