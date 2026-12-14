import { __, getApiAccess } from '../getApiAccess.js';

describe('getApiAccess', () => {
  const access = {
    upstream: 'https://api.anthropic.com',
    secret: 'ANTHROPIC_API_KEY_PRO',
  };

  beforeEach(() => {
    vi.spyOn(__, 'run').mockReturnValue({ stdout: 'real-key' });
  });
  afterEach(() => {
    vi.unstubAllEnvs();
  });

  describe.each([
    { title: 'in the sandbox', sandbox: '1' },
    { title: 'outside the sandbox', sandbox: '' },
  ])('$title', ({ sandbox }) => {
    beforeEach(() => {
      vi.stubEnv('OROSHI_SANDBOX', sandbox);
    });

    it('returns the upstream and the secret-read output', async () => {
      const actual = await getApiAccess(access);

      expect(actual).toEqual({
        baseUrl: 'https://api.anthropic.com',
        key: 'real-key',
      });
      expect(__.run).toHaveBeenCalledWith(
        ['secret-read', 'ANTHROPIC_API_KEY_PRO'],
        { stdout: false },
      );
    });

    it('throws when secret-read fails', async () => {
      vi.spyOn(__, 'run').mockImplementation(() => {
        throw new Error('Unknown secret ANTHROPIC_API_KEY_PRO');
      });

      let actual = null;
      try {
        await getApiAccess(access);
      } catch (error) {
        actual = error;
      }

      expect(actual).toHaveProperty('code', 'API_ACCESS_SECRET_FAILED');
      expect(actual).toHaveProperty(
        'message',
        'Unknown secret ANTHROPIC_API_KEY_PRO',
      );
    });
  });

  it('does not expose the removed profile reading', () => {
    expect(__).not.toHaveProperty('readProfile');
  });
});
