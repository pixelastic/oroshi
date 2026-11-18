import { exists, read } from 'firost';
import { COMMAND, __, main } from '../__lib/git-commit-message.js';

describe('git-commit-message', () => {
  /**
   * @param {string[]} command - Command passed to run
   * @returns {string|undefined} Path given to --text-file, if any
   */
  const getTextFile = (command) => {
    const flagIndex = command.indexOf('--text-file');
    return flagIndex === -1 ? undefined : command[flagIndex + 1];
  };

  beforeEach(() => {
    vi.spyOn(__, 'init').mockImplementation(() => {});
    vi.spyOn(__, 'getStrategy').mockReturnValue({
      getPrompt: vi.fn().mockReturnValue('prompt'),
      getDiff: vi.fn().mockReturnValue('some diff'),
    });
    vi.spyOn(__, 'run').mockReturnValue({ stdout: 'feat: message' });
    vi.spyOn(__, 'getRepo').mockReturnValue({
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

  it('outputs hardcoded message when only yarn.lock is staged', async () => {
    vi.spyOn(__, 'getRepo').mockReturnValue({
      stagedFilesWithStatus: vi
        .fn()
        .mockReturnValue([{ name: 'yarn.lock', status: 'modified' }]),
    });

    await main();

    expect(console.log).toHaveBeenCalledWith('chore(deps): update yarn.lock');
    expect(__.getStrategy).not.toHaveBeenCalled();
    expect(__.run).not.toHaveBeenCalled();
  });

  describe('with staged files', () => {
    it('runs the command with a text file holding the instruction then the diff', async () => {
      let textFile = null;
      let textFileContent = null;
      __.run.mockImplementation(async (command) => {
        textFile = getTextFile(command);
        textFileContent = await read(textFile);
        return { stdout: 'feat: message' };
      });

      await main();

      expect(__.run).toHaveBeenCalledWith(
        [...COMMAND, '--text-file', textFile],
        { stdout: false },
      );
      expect(textFileContent).toEqual('prompt\n\nsome diff');
    });

    it('prints the formatted message', async () => {
      await main();

      expect(__.formatMessage).toHaveBeenCalledWith('feat: message');
      expect(console.log).toHaveBeenCalledWith('feat: message');
    });

    it('removes the text file after a successful call', async () => {
      await main();

      const textFile = getTextFile(__.run.mock.calls[0][0]);
      expect(textFile).toMatch(/prompt\.md$/);
      expect(await exists(textFile)).toEqual(false);
    });

    it('fails and removes the text file when the command fails', async () => {
      __.run.mockImplementation(() => {
        throw new Error('command failed');
      });

      let actual = null;
      try {
        await main();
      } catch (error) {
        actual = error;
      }

      const textFile = getTextFile(__.run.mock.calls[0][0]);
      expect(actual).toHaveProperty('message', 'command failed');
      expect(console.log).not.toHaveBeenCalled();
      expect(textFile).toMatch(/prompt\.md$/);
      expect(await exists(textFile)).toEqual(false);
    });
  });
});
