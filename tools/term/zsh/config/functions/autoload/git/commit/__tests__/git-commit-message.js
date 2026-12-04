import { exists, glob, read, remove, tmpDirectory } from 'firost';
import { __, main } from '../__lib/git-commit-message.js';

describe('git-commit-message', () => {
  beforeEach(() => {
    vi.spyOn(__, 'init').mockImplementation(() => {});
    vi.spyOn(__, 'getStrategy').mockReturnValue({
      getPrompt: vi.fn().mockReturnValue('prompt'),
      getDiff: vi.fn().mockReturnValue('some diff'),
    });
    vi.spyOn(__, 'askModel').mockReturnValue('raw output');
    vi.spyOn(__, 'getRepo').mockReturnValue({
      stagedFilesWithStatus: vi
        .fn()
        .mockReturnValue([{ name: 'src/index.js', status: 'modified' }]),
    });
    vi.spyOn(__, 'formatMessage').mockReturnValue('feat: message');
    vi.spyOn(__, 'isPlanCommit').mockReturnValue(false);
    vi.spyOn(__, 'getPlanPrompt').mockReturnValue('plan prompt');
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
    expect(__.askModel).not.toHaveBeenCalled();
  });

  it('exits non-zero and asks no Model when the diff is empty', async () => {
    __.getStrategy.mockReturnValue({
      getPrompt: vi.fn().mockReturnValue('prompt'),
      getDiff: vi.fn().mockReturnValue('  \n'),
    });

    let actual = null;
    try {
      await main();
    } catch (error) {
      actual = error;
    }

    expect(actual).toHaveProperty('message', 'process.exit(1)');
    expect(console.log).not.toHaveBeenCalled();
    expect(__.askModel).not.toHaveBeenCalled();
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

    it('asks no Model', async () => {
      await main();

      expect(__.askModel).not.toHaveBeenCalled();
    });
  });

  describe('with staged files', () => {
    it('asks the Model once, with a text file holding the prompt then the diff', async () => {
      let textFileContent = null;
      __.askModel.mockImplementation(async (textFile) => {
        textFileContent = await read(textFile);
        return 'raw output';
      });

      await main();

      expect(__.askModel).toHaveBeenCalledTimes(1);
      expect(textFileContent).toEqual('prompt\n\nsome diff');
    });

    it('adds the plan prompt between the prompt and the diff when creating a plan', async () => {
      __.isPlanCommit.mockReturnValue(true);
      let textFileContent = null;
      __.askModel.mockImplementation(async (textFile) => {
        textFileContent = await read(textFile);
        return 'raw output';
      });

      await main('/plans/my-plan');

      expect(__.isPlanCommit).toHaveBeenCalledWith('/plans/my-plan', [
        { name: 'src/index.js', status: 'modified' },
      ]);
      expect(textFileContent).toEqual('prompt\n\nplan prompt\n\nsome diff');
    });

    it('prints the formatted output of the Model', async () => {
      await main();

      expect(__.formatMessage).toHaveBeenCalledWith('raw output');
      expect(console.log).toHaveBeenCalledTimes(1);
      expect(console.log).toHaveBeenCalledWith('feat: message');
    });

    describe('with a state folder', () => {
      let stateFolder;
      beforeEach(() => {
        stateFolder = tmpDirectory('git-commit-message-state');
        vi.stubEnv('OROSHI_FOLDER_STATE', stateFolder);
      });
      afterEach(async () => {
        vi.unstubAllEnvs();
        await remove(stateFolder);
      });

      it('writes no record to the state folder', async () => {
        await main();

        const actual = await glob(`${stateFolder}/**/*`);
        expect(actual).toEqual([]);
      });
    });

    it('removes the text file after a successful call', async () => {
      await main();

      const textFile = __.askModel.mock.calls[0][0];
      expect(textFile).toMatch(/prompt\.md$/);
      expect(await exists(textFile)).toEqual(false);
    });

    it('throws the error of the Model, prints nothing and removes the text file', async () => {
      const modelError = new Error('model down');
      __.askModel.mockImplementation(() => {
        throw modelError;
      });

      let actual = null;
      try {
        await main();
      } catch (error) {
        actual = error;
      }

      const textFile = __.askModel.mock.calls[0][0];
      expect(actual).toBe(modelError);
      expect(console.log).not.toHaveBeenCalled();
      expect(__.formatMessage).not.toHaveBeenCalled();
      expect(await exists(textFile)).toEqual(false);
    });
  });
});
