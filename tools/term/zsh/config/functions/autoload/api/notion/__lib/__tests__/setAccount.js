import { __ as configInternals, getConfig } from '../getConfig.js';
import { setAccount } from '../setAccount.js';

describe('setAccount', () => {
  beforeEach(() => {
    vi.spyOn(configInternals, 'getApiAccess').mockImplementation((service) => ({
      baseUrl: 'https://example.com',
      key: `${service}-key`,
    }));
  });
  afterEach(() => {
    setAccount();
  });

  it.each([
    { title: 'a named account', input: 'perso', expected: 'notion_perso-key' },
    { title: 'an empty value', input: '', expected: 'notion-key' },
    { title: 'no value', input: undefined, expected: 'notion-key' },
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
