import { __, getConfig } from '../getConfig.js';

describe('getConfig', () => {
  beforeEach(() => {
    vi.spyOn(__, 'getApiAccess').mockImplementation((service) => ({
      baseUrl: `https://${service}.example.com`,
      key: `${service}-key`,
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
        baseUrl: 'https://circleci.example.com',
        key: 'circleci-key',
      },
    },
    {
      title: 'named account',
      input: 'perso',
      expected: {
        baseUrl: 'https://circleci_perso.example.com',
        key: 'circleci_perso-key',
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

  it('passes on the error of an unreachable key', async () => {
    __.getApiAccess.mockImplementation(() => {
      throw new Error('Unknown secret');
    });

    let actual = null;
    try {
      await getConfig();
    } catch (error) {
      actual = error;
    }

    expect(actual).toHaveProperty('message', 'Unknown secret');
  });
});
