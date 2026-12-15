import { __ as configInternals, getConfig } from '../getConfig.js';
import { setAccount } from '../setAccount.js';

describe('setAccount', () => {
  beforeEach(() => {
    vi.spyOn(configInternals, 'readSecret').mockImplementation(
      (secret) => `${secret}-key`,
    );
  });
  afterEach(() => {
    setAccount();
  });

  it.each([
    {
      title: 'a named account',
      input: 'perso',
      expected: 'CIRCLECI_TOKEN_PERSO-key',
    },
    { title: 'an empty value', input: '', expected: 'CIRCLECI_TOKEN-key' },
    { title: 'no value', input: undefined, expected: 'CIRCLECI_TOKEN-key' },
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
