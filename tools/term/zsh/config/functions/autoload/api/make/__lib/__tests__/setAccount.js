import { __, getConfig } from '../getConfig.js';
import { setAccount } from '../setAccount.js';

describe('setAccount', () => {
  beforeEach(() => {
    vi.spyOn(__, 'getApiAccess').mockImplementation((access) => ({
      baseUrl: access.upstream,
      key: `${access.secret}-key`,
    }));
    vi.stubEnv('MAKE_DOT_COM_TEAM_ID', '1');
    vi.stubEnv('MAKE_DOT_COM_TEAM_ID_PERSO', '2');
  });
  afterEach(() => {
    setAccount();
    vi.unstubAllEnvs();
  });

  it.each([
    {
      title: 'a named account',
      input: 'perso',
      expected: 'MAKE_DOT_COM_API_KEY_PERSO-key',
    },
    {
      title: 'an empty value',
      input: '',
      expected: 'MAKE_DOT_COM_API_KEY-key',
    },
    {
      title: 'no value',
      input: undefined,
      expected: 'MAKE_DOT_COM_API_KEY-key',
    },
  ])(
    'selects the right credentials for $title',
    async ({ input, expected }) => {
      setAccount('perso');
      setAccount(input);

      const actual = await getConfig();

      expect(actual).toHaveProperty('key', expected);
    },
  );
});
