import { __, getConfig } from '../getConfig.js';

describe('getConfig', () => {
  beforeEach(() => {
    vi.spyOn(__, 'getApiAccess').mockImplementation((access) => ({
      baseUrl: access.upstream,
      key: `${access.secret}-key`,
    }));
    vi.stubEnv('MAKE_DOT_COM_TEAM_ID', '1');
    vi.stubEnv('MAKE_DOT_COM_TEAM_ID_PERSO', '2');
  });
  afterEach(() => {
    __.account = null;
    vi.unstubAllEnvs();
  });

  it.each([
    {
      title: 'default account',
      input: null,
      expected: {
        baseUrl: 'https://eu2.make.com',
        key: 'MAKE_DOT_COM_API_KEY-key',
        teamId: '1',
      },
    },
    {
      title: 'named account',
      input: 'perso',
      expected: {
        baseUrl: 'https://eu2.make.com',
        key: 'MAKE_DOT_COM_API_KEY_PERSO-key',
        teamId: '2',
      },
    },
  ])(
    'returns the base URL, the key and the team ID of the $title',
    async ({ input, expected }) => {
      __.account = input;

      const actual = await getConfig();

      expect(actual).toEqual(expected);
    },
  );

  it('throws when the team ID is empty', async () => {
    vi.stubEnv('MAKE_DOT_COM_TEAM_ID', '');

    let actual = null;
    try {
      await getConfig();
    } catch (error) {
      actual = error;
    }

    expect(actual).toHaveProperty('code', 'MAKE_CREDENTIALS_MISSING');
    expect(actual).toHaveProperty('message', 'Set MAKE_DOT_COM_TEAM_ID');
  });
});
