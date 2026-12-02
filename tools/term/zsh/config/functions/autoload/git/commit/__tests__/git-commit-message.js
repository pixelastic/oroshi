import { exists, read } from 'firost';
import { __, main } from '../__lib/git-commit-message.js';

describe('git-commit-message', () => {
  const results = [
    { name: 'sonnet', output: 'raw sonnet output' },
    { name: 'small', output: 'raw small output' },
    { name: 'medium', output: 'raw medium output' },
    { name: 'haiku', output: 'raw haiku output' },
  ];

  beforeEach(() => {
    vi.spyOn(__, 'init').mockImplementation(() => {});
    vi.spyOn(__, 'getStrategy').mockReturnValue({
      getPrompt: vi.fn().mockReturnValue('prompt'),
      getDiff: vi.fn().mockReturnValue('some diff'),
    });
    vi.spyOn(__, 'generateWithShadows').mockReturnValue(results);
    vi.spyOn(__, 'saveShadowRecord').mockReturnValue();
    vi.spyOn(__, 'getRepo').mockReturnValue({
      root: '/repo/my-worktree',
      stagedFilesWithStatus: vi
        .fn()
        .mockReturnValue([{ name: 'src/index.js', status: 'modified' }]),
    });
    vi.spyOn(__, 'formatMessage').mockReturnValue('feat: message');
    vi.spyOn(process, 'exit').mockImplementation((code) => {
      throw new Error(`process.exit(${code})`);
    });
    vi.spyOn(console, 'log').mockImplementation(() => {});
  });

  it('exits non-zero with no stdout when no staged files', async () => {
    vi.spyOn(__, 'getRepo').mockReturnValue({
      stagedFilesWithStatus: vi.fn().mockReturnValue([]),
    });

    let actual = null;
    try {
      await main();
    } catch (error) {
      actual = error;
    }

    expect(actual).toHaveProperty('message', 'process.exit(1)');
    expect(console.log).not.toHaveBeenCalled();
  });

  it('calls no Model and writes no record when no staged files', async () => {
    vi.spyOn(__, 'getRepo').mockReturnValue({
      stagedFilesWithStatus: vi.fn().mockReturnValue([]),
    });

    let actual = null;
    try {
      await main();
    } catch (error) {
      actual = error;
    }

    expect(actual).toHaveProperty('message', 'process.exit(1)');
    expect(__.generateWithShadows).not.toHaveBeenCalled();
    expect(__.saveShadowRecord).not.toHaveBeenCalled();
  });

  describe('when only yarn.lock is staged', () => {
    beforeEach(() => {
      vi.spyOn(__, 'getRepo').mockReturnValue({
        stagedFilesWithStatus: vi
          .fn()
          .mockReturnValue([{ name: 'yarn.lock', status: 'modified' }]),
      });
    });

    it('outputs a hardcoded message', async () => {
      await main();

      expect(console.log).toHaveBeenCalledWith('chore(deps): update yarn.lock');
      expect(__.getStrategy).not.toHaveBeenCalled();
    });

    it('calls no Model and writes no record', async () => {
      await main();

      expect(__.generateWithShadows).not.toHaveBeenCalled();
      expect(__.saveShadowRecord).not.toHaveBeenCalled();
    });
  });

  describe('with staged files', () => {
    it('calls the Models with a text file holding the instruction then the diff', async () => {
      let textFileContent = null;
      __.generateWithShadows.mockImplementation(async (textFile) => {
        textFileContent = await read(textFile);
        return results;
      });

      await main();

      expect(textFileContent).toEqual('prompt\n\nsome diff');
    });

    it('prints the formatted Sonnet message, not the shadow outputs', async () => {
      await main();

      expect(__.formatMessage).toHaveBeenCalledWith('raw sonnet output');
      expect(console.log).toHaveBeenCalledTimes(1);
      expect(console.log).toHaveBeenCalledWith('feat: message');
    });

    it('still prints the Sonnet message and saves the record when shadows fail', async () => {
      const failedResults = [
        { name: 'sonnet', status: 'ok', output: 'raw sonnet output' },
        { name: 'small', status: 'error', output: '' },
        { name: 'medium', status: 'timeout', output: '' },
        { name: 'haiku', status: 'error', output: '' },
      ];
      __.generateWithShadows.mockReturnValue(failedResults);

      await main();

      expect(console.log).toHaveBeenCalledTimes(1);
      expect(console.log).toHaveBeenCalledWith('feat: message');
      expect(__.saveShadowRecord).toHaveBeenCalledWith({
        input: 'prompt\n\nsome diff',
        results: failedResults,
        repoRoot: '/repo/my-worktree',
      });
      expect(process.exit).not.toHaveBeenCalled();
    });

    describe('when Sonnet fails', () => {
      const sonnetError = new Error('sonnet down');
      const failedResults = [
        { name: 'sonnet', status: 'error', output: '', error: sonnetError },
        { name: 'small', status: 'ok', output: 'raw small output' },
        { name: 'medium', status: 'ok', output: 'raw medium output' },
      ];

      beforeEach(() => {
        __.generateWithShadows.mockReturnValue(failedResults);
      });

      it('saves the full record, shadows included, before failing', async () => {
        try {
          await main();
        } catch (_err) {
          // Asserted in the next test
        }

        expect(__.saveShadowRecord).toHaveBeenCalledWith({
          input: 'prompt\n\nsome diff',
          results: failedResults,
          repoRoot: '/repo/my-worktree',
        });
      });

      it('throws the Sonnet error', async () => {
        let actual = null;
        try {
          await main();
        } catch (error) {
          actual = error;
        }

        expect(actual).toBe(sonnetError);
      });

      it('prints no commit message', async () => {
        try {
          await main();
        } catch (_err) {
          // Asserted in the previous test
        }

        expect(console.log).not.toHaveBeenCalled();
        expect(__.formatMessage).not.toHaveBeenCalled();
      });
    });

    it('propagates the error when the record cannot be written', async () => {
      __.saveShadowRecord.mockImplementation(() => {
        throw new Error('disk full');
      });

      let actual = null;
      try {
        await main();
      } catch (error) {
        actual = error;
      }

      expect(actual).toHaveProperty('message', 'disk full');
      expect(console.log).not.toHaveBeenCalled();
    });

    it('saves a record of the input and the results', async () => {
      await main();

      expect(__.saveShadowRecord).toHaveBeenCalledWith({
        input: 'prompt\n\nsome diff',
        results,
        repoRoot: '/repo/my-worktree',
      });
    });

    it('removes the text file after a successful call', async () => {
      await main();

      const textFile = __.generateWithShadows.mock.calls[0][0];
      expect(textFile).toMatch(/prompt\.md$/);
      expect(await exists(textFile)).toEqual(false);
    });

    it('fails and removes the text file when the Models fail', async () => {
      __.generateWithShadows.mockImplementation(() => {
        throw new Error('command failed');
      });

      let actual = null;
      try {
        await main();
      } catch (error) {
        actual = error;
      }

      const textFile = __.generateWithShadows.mock.calls[0][0];
      expect(actual).toHaveProperty('message', 'command failed');
      expect(console.log).not.toHaveBeenCalled();
      expect(__.saveShadowRecord).not.toHaveBeenCalled();
      expect(textFile).toMatch(/prompt\.md$/);
      expect(await exists(textFile)).toEqual(false);
    });
  });
});
