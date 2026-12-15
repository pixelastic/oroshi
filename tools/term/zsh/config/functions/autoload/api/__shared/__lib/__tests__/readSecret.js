import { __, readSecret } from '../readSecret.js';

describe('readSecret', () => {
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

    it('returns the secret-read output', async () => {
      const actual = await readSecret('ANTHROPIC_API_KEY_PRO');

      expect(actual).toEqual('real-key');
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
        await readSecret('ANTHROPIC_API_KEY_PRO');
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
});
