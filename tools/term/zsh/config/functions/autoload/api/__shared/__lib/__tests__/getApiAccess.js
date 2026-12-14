import { __, getApiAccess } from '../getApiAccess.js';

describe('getApiAccess', () => {
  const profile = {
    network: {
      credentials: ['make'],
      custom_credentials: {
        make: {
          upstream: 'https://eu2.make.com',
          credential_key: 'cmd://make',
          env_var: 'MAKE_API_KEY',
          credential_format: 'Token {}',
        },
      },
    },
    credential_capture: {
      make: {
        command: [
          '/home/tim/.oroshi/private/secrets/bin/secret-read',
          'MAKE_DOT_COM_API_KEY',
        ],
      },
    },
  };

  beforeEach(() => {
    vi.spyOn(__, 'readProfile').mockReturnValue(profile);
    vi.spyOn(__, 'run').mockReturnValue({ stdout: 'real-key' });
  });
  afterEach(() => {
    vi.unstubAllEnvs();
  });

  describe.each([
    { title: 'in the sandbox', sandbox: '1' },
    { title: 'outside the sandbox', sandbox: '' },
  ])('with an upstream and a secret $title', ({ sandbox }) => {
    beforeEach(() => {
      vi.stubEnv('OROSHI_SANDBOX', sandbox);
    });
    const options = {
      upstream: 'https://api.anthropic.com',
      secret: 'ANTHROPIC_API_KEY_PRO',
    };

    it('returns the upstream and the secret-read output', async () => {
      const actual = await getApiAccess(options);

      expect(actual).toEqual({
        baseUrl: 'https://api.anthropic.com',
        key: 'real-key',
      });
      expect(__.run).toHaveBeenCalledWith(
        ['secret-read', 'ANTHROPIC_API_KEY_PRO'],
        { stdout: false },
      );
    });

    it('does not read the nono profile', async () => {
      await getApiAccess(options);

      expect(__.readProfile).not.toHaveBeenCalled();
    });
  });

  describe('in the sandbox', () => {
    beforeEach(() => {
      vi.stubEnv('OROSHI_SANDBOX', '1');
      vi.stubEnv('MAKE_BASE_URL', 'http://127.0.0.1:4242/make');
      vi.stubEnv('MAKE_API_KEY', 'placeholder-key');
    });

    it('returns the proxy URL and the placeholder key', async () => {
      const actual = await getApiAccess('make');

      expect(actual).toEqual({
        baseUrl: 'http://127.0.0.1:4242/make',
        key: 'placeholder-key',
      });
    });

    it('never calls secret-read', async () => {
      await getApiAccess('make');

      expect(__.run).not.toHaveBeenCalled();
    });

    it.each([{ variable: 'MAKE_BASE_URL' }, { variable: 'MAKE_API_KEY' }])(
      'throws when $variable is empty',
      async ({ variable }) => {
        vi.stubEnv(variable, '');

        let actual = null;
        try {
          await getApiAccess('make');
        } catch (error) {
          actual = error;
        }

        expect(actual).toHaveProperty('code', 'API_ACCESS_SANDBOX_INCOMPLETE');
        expect(actual).toHaveProperty('message', `Set ${variable}`);
      },
    );
  });

  describe('outside the sandbox', () => {
    it('returns the upstream URL and the real key', async () => {
      const actual = await getApiAccess('make');

      expect(actual).toEqual({
        baseUrl: 'https://eu2.make.com',
        key: 'real-key',
      });
    });

    it('reads the key with secret-read', async () => {
      await getApiAccess('make');

      expect(__.run).toHaveBeenCalledWith(
        ['secret-read', 'MAKE_DOT_COM_API_KEY'],
        { stdout: false },
      );
    });

    it('throws on an unknown service', async () => {
      let actual = null;
      try {
        await getApiAccess('unknown');
      } catch (error) {
        actual = error;
      }

      expect(actual).toHaveProperty('code', 'API_ACCESS_UNKNOWN_SERVICE');
      expect(actual).toHaveProperty(
        'message',
        'No route for unknown in the nono profile',
      );
    });

    it('throws when the route has no secret-read capture', async () => {
      vi.spyOn(__, 'readProfile').mockReturnValue({
        ...profile,
        credential_capture: { make: { command: ['gh', 'auth', 'token'] } },
      });

      let actual = null;
      try {
        await getApiAccess('make');
      } catch (error) {
        actual = error;
      }

      expect(actual).toHaveProperty('code', 'API_ACCESS_SECRET_MISSING');
    });

    it('throws when secret-read fails', async () => {
      vi.spyOn(__, 'run').mockImplementation(() => {
        throw new Error('Unknown secret MAKE_DOT_COM_API_KEY');
      });

      let actual = null;
      try {
        await getApiAccess('make');
      } catch (error) {
        actual = error;
      }

      expect(actual).toHaveProperty('code', 'API_ACCESS_SECRET_FAILED');
      expect(actual).toHaveProperty(
        'message',
        'Unknown secret MAKE_DOT_COM_API_KEY',
      );
    });
  });
});
