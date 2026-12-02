import { exists, glob, read, remove, tmpDirectory, write } from 'firost';
import { saveShadowRecord } from '../__lib/saveShadowRecord.js';

describe('saveShadowRecord', () => {
  let testDirectory;
  const results = [
    {
      name: 'sonnet',
      modelId: 'anthropic/claude-sonnet-5-5',
      status: 'ok',
      durationMs: 1200,
      output: 'feat: from sonnet',
    },
    {
      name: 'small',
      modelId: 'enablers/small',
      status: 'ok',
      durationMs: 300,
      output: 'feat: from small',
    },
    {
      name: 'medium',
      modelId: 'enablers/medium',
      status: 'ok',
      durationMs: 800,
      output: 'feat: from medium',
    },
    {
      name: 'haiku',
      modelId: 'anthropic/claude-haiku-5-5',
      status: 'ok',
      durationMs: 400,
      output: 'feat: from haiku',
    },
  ];
  /**
   * @returns {string} Path of the record folder expected for the faked date
   */
  const recordFolder = () =>
    `${testDirectory}/commit-shadow/2026-12-02T143005-my-worktree`;

  beforeEach(async () => {
    testDirectory = tmpDirectory('saveShadowRecord');
    vi.stubEnv('OROSHI_FOLDER_STATE', testDirectory);
    vi.useFakeTimers({ toFake: ['Date'] });
    vi.setSystemTime(new Date(2026, 11, 2, 14, 30, 5));

    await saveShadowRecord({
      input: 'the prompt\n\nthe diff',
      results,
      repoRoot: '/home/tim/worktrees/my-worktree',
    });
  });
  afterEach(async () => {
    vi.useRealTimers();
    vi.unstubAllEnvs();
    await remove(testDirectory);
  });

  describe('when Sonnet fails', () => {
    beforeEach(async () => {
      await saveShadowRecord({
        input: 'the prompt\n\nthe diff',
        results: [
          {
            name: 'sonnet',
            modelId: 'anthropic/claude-sonnet-5-5',
            status: 'error',
            durationMs: 40,
            output: '',
            error: new Error('sonnet down'),
          },
          results[1],
          results[2],
        ],
        repoRoot: '/home/tim/worktrees/my-worktree',
      });
    });

    it.each([
      {
        title: 'writes sonnet.md with status error and an empty body',
        file: 'sonnet.md',
        expected:
          '---\nmodel: anthropic/claude-sonnet-5-5\nstatus: error\nduration_ms: 40\n---',
      },
      {
        title: 'writes the shadow files too',
        file: 'small.md',
        expected:
          '---\nmodel: enablers/small\nstatus: ok\nduration_ms: 300\n---\nfeat: from small',
      },
    ])('$title', async ({ file, expected }) => {
      const actual = await read(`${recordFolder()}/${file}`);

      expect(actual).toEqual(expected);
    });
  });

  it('propagates the error when the record cannot be written', async () => {
    // A file where the state folder should be makes mkdirp fail
    const blocker = `${testDirectory}/blocker`;
    await write('not a folder', blocker);
    vi.stubEnv('OROSHI_FOLDER_STATE', blocker);

    let actual = null;
    try {
      await saveShadowRecord({
        input: 'the prompt\n\nthe diff',
        results,
        repoRoot: '/home/tim/worktrees/my-worktree',
      });
    } catch (error) {
      actual = error;
    }

    expect(actual).toBeInstanceOf(Error);
  });

  describe('when shadows fail', () => {
    beforeEach(async () => {
      await saveShadowRecord({
        input: 'the prompt\n\nthe diff',
        results: [
          results[0],
          {
            name: 'small',
            modelId: 'enablers/small',
            status: 'error',
            durationMs: 50,
            output: '',
          },
          {
            name: 'medium',
            modelId: 'enablers/medium',
            status: 'timeout',
            durationMs: 60000,
            output: '',
          },
        ],
        repoRoot: '/home/tim/worktrees/my-worktree',
      });
    });

    it.each([
      {
        file: 'small.md',
        expected:
          '---\nmodel: enablers/small\nstatus: error\nduration_ms: 50\n---',
      },
      {
        file: 'medium.md',
        expected:
          '---\nmodel: enablers/medium\nstatus: timeout\nduration_ms: 60000\n---',
      },
    ])(
      'writes $file with its status and an empty body',
      async ({ file, expected }) => {
        const actual = await read(`${recordFolder()}/${file}`);

        expect(actual).toEqual(expected);
      },
    );

    it('writes the other Models normally', async () => {
      const actual = await read(`${recordFolder()}/sonnet.md`);

      expect(actual).toEqual(
        '---\nmodel: anthropic/claude-sonnet-5-5\nstatus: ok\nduration_ms: 1200\n---\nfeat: from sonnet',
      );
    });
  });

  it('names the folder <timestamp>-<worktree> under commit-shadow', async () => {
    const actual = await glob(`${testDirectory}/commit-shadow/*`, {
      directories: true,
    });

    expect(actual).toEqual([recordFolder()]);
  });

  it('writes input.md with the exact prompt and diff', async () => {
    const actual = await read(`${recordFolder()}/input.md`);

    expect(actual).toEqual('the prompt\n\nthe diff');
  });

  it.each([
    {
      file: 'sonnet.md',
      expected:
        '---\nmodel: anthropic/claude-sonnet-5-5\nstatus: ok\nduration_ms: 1200\n---\nfeat: from sonnet',
    },
    {
      file: 'small.md',
      expected:
        '---\nmodel: enablers/small\nstatus: ok\nduration_ms: 300\n---\nfeat: from small',
    },
    {
      file: 'medium.md',
      expected:
        '---\nmodel: enablers/medium\nstatus: ok\nduration_ms: 800\n---\nfeat: from medium',
    },
    {
      file: 'haiku.md',
      expected:
        '---\nmodel: anthropic/claude-haiku-5-5\nstatus: ok\nduration_ms: 400\n---\nfeat: from haiku',
    },
  ])(
    'writes $file with frontmatter then the output',
    async ({ file, expected }) => {
      const actual = await read(`${recordFolder()}/${file}`);

      expect(actual).toEqual(expected);
      expect(await exists(`${recordFolder()}/${file}`)).toEqual(true);
    },
  );
});
