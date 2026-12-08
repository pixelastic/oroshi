import { firostError } from 'firost';
import { __, getConfig } from '../getConfig.js';

describe('getConfig', () => {
  beforeEach(() => {
    vi.stubEnv('CONFLUENCE_CLOUD_ID', 'default-cloud');
    vi.stubEnv('CONFLUENCE_DOMAIN', 'work.atlassian.net');
    vi.stubEnv('CONFLUENCE_CLOUD_ID_PERSO', 'perso-cloud');
    vi.stubEnv('CONFLUENCE_DOMAIN_PERSO', 'home.atlassian.net');
    vi.spyOn(__, 'getApiAccess').mockImplementation((service) => ({
      baseUrl: `https://${service}.example.com`,
      key: `${service}-key`,
    }));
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
        baseUrl: 'https://confluence.example.com',
        key: 'confluence-key',
        cloudId: 'default-cloud',
        domain: 'work.atlassian.net',
      },
    },
    {
      title: 'named account',
      input: 'perso',
      expected: {
        baseUrl: 'https://confluence_perso.example.com',
        key: 'confluence_perso-key',
        cloudId: 'perso-cloud',
        domain: 'home.atlassian.net',
      },
    },
  ])(
    'returns the base URL, the key and the site of the $title',
    async ({ input, expected }) => {
      __.account = input;

      const actual = await getConfig();

      expect(actual).toEqual(expected);
    },
  );

  it.each([
    { variable: 'CONFLUENCE_CLOUD_ID' },
    { variable: 'CONFLUENCE_DOMAIN' },
  ])('throws when $variable is empty', async ({ variable }) => {
    vi.stubEnv(variable, '');

    let actual = null;
    try {
      await getConfig();
    } catch (error) {
      actual = error;
    }

    expect(actual).toHaveProperty('code', 'CONFLUENCE_CREDENTIALS_MISSING');
    expect(actual).toHaveProperty('message', `Set ${variable}`);
  });

  it('names the suffixed variable in the error of a named account', async () => {
    __.account = 'perso';
    vi.stubEnv('CONFLUENCE_CLOUD_ID_PERSO', '');

    let actual = null;
    try {
      await getConfig();
    } catch (error) {
      actual = error;
    }

    expect(actual).toHaveProperty('message', 'Set CONFLUENCE_CLOUD_ID_PERSO');
  });

  it('lets the error of getApiAccess through when the secret is missing', async () => {
    __.getApiAccess.mockImplementation(() => {
      throw firostError(
        'API_ACCESS_SECRET_FAILED',
        'Unknown secret CONFLUENCE_API_TOKEN',
      );
    });

    let actual = null;
    try {
      await getConfig();
    } catch (error) {
      actual = error;
    }

    expect(actual).toHaveProperty('code', 'API_ACCESS_SECRET_FAILED');
    expect(actual).toHaveProperty(
      'message',
      'Unknown secret CONFLUENCE_API_TOKEN',
    );
  });
});
