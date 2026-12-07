import { __, getConfig } from '../getConfig.js';
import { setAccount } from '../setAccount.js';

describe('setAccount', () => {
  beforeEach(() => {
    vi.spyOn(__, 'getApiAccess').mockImplementation((service) => ({
      baseUrl: 'https://eu2.make.com',
      key: `${service}-key`,
    }));
    vi.stubEnv('MAKE_DOT_COM_TEAM_ID', '1');
    vi.stubEnv('MAKE_DOT_COM_TEAM_ID_PERSO', '2');
  });
  afterEach(() => {
    setAccount();
    vi.unstubAllEnvs();
  });

  it.each([
    { title: 'a named account', input: 'perso', expected: 'make_perso-key' },
    { title: 'an empty value', input: '', expected: 'make-key' },
    { title: 'no value', input: undefined, expected: 'make-key' },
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
