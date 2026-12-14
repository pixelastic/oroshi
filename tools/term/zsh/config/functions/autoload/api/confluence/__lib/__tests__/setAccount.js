import { __ as configInternals, getConfig } from '../getConfig.js';
import { setAccount } from '../setAccount.js';

describe('setAccount', () => {
  beforeEach(() => {
    vi.stubEnv('CONFLUENCE_CLOUD_ID', 'default-cloud');
    vi.stubEnv('CONFLUENCE_DOMAIN', 'work.atlassian.net');
    vi.stubEnv('CONFLUENCE_CLOUD_ID_PERSO', 'perso-cloud');
    vi.stubEnv('CONFLUENCE_DOMAIN_PERSO', 'home.atlassian.net');
    vi.spyOn(configInternals, 'getApiAccess').mockImplementation((access) => ({
      baseUrl: 'https://example.com',
      key: `${access.secret}-key`,
    }));
  });
  afterEach(() => {
    setAccount();
    vi.unstubAllEnvs();
  });

  it.each([
    {
      title: 'a named account',
      input: 'perso',
      expected: {
        key: 'CONFLUENCE_API_TOKEN_PERSO-key',
        cloudId: 'perso-cloud',
      },
    },
    {
      title: 'an empty value',
      input: '',
      expected: { key: 'CONFLUENCE_API_TOKEN-key', cloudId: 'default-cloud' },
    },
    {
      title: 'no value',
      input: undefined,
      expected: { key: 'CONFLUENCE_API_TOKEN-key', cloudId: 'default-cloud' },
    },
  ])(
    'selects the right credentials for $title',
    async ({ input, expected }) => {
      setAccount('perso');
      setAccount(input);

      const actual = await getConfig();

      expect(actual).toMatchObject(expected);
    },
  );
});
