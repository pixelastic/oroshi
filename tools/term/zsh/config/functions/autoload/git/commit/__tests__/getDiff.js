import { __, getDiff } from '../__lib/getDiff.js';

describe('getDiff', () => {
  describe('isBinaryDiff', () => {
    it.each([
      ['undefined', undefined, true],
      ['empty string', '', true],
      ['whitespace only', ' \n\t', true],
      [
        'binary placeholder',
        'Binary files a/db.sqlite and b/db.sqlite differ',
        true,
      ],
      [
        'binary placeholder after a header',
        'diff --git a/db.sqlite b/db.sqlite\nBinary files a/db.sqlite and b/db.sqlite differ',
        true,
      ],
      ['text diff', 'diff --git a/app.js b/app.js\n+foo', false],
      [
        'text diff mentioning binary files mid-line',
        '+// Binary files are skipped',
        false,
      ],
    ])('%s', (_name, diff, expected) => {
      const actual = __.isBinaryDiff(diff);
      expect(actual).toEqual(expected);
    });
  });

  let mockRun;
  let mockStagedFilesWithStatus;

  beforeEach(() => {
    mockRun = vi.fn();
    mockStagedFilesWithStatus = vi.fn();
    vi.spyOn(__, 'getRepo').mockReturnValue({
      stagedFilesWithStatus: mockStagedFilesWithStatus,
      run: mockRun,
    });
  });

  describe('rename-only', () => {
    it('returns rename fallback block when all files are 100% renames', async () => {
      mockStagedFilesWithStatus.mockReturnValue([
        {
          name: 'new/path.js',
          status: 'renamed',
          from: 'old/path.js',
          similarity: 100,
        },
      ]);

      const actual = await getDiff([]);

      expect(actual).toEqual(
        'Files renamed:\n- old/path.js \u2192 new/path.js',
      );
      expect(mockRun).not.toHaveBeenCalled();
    });

    it('handles renames with spaces in filenames', async () => {
      mockStagedFilesWithStatus.mockReturnValue([
        {
          name: 'Super Mario Bros 3/game.rom',
          status: 'renamed',
          from: 'Super Mario Bros/game.rom',
          similarity: 100,
        },
      ]);

      const actual = await getDiff([]);

      expect(actual).toEqual(
        'Files renamed:\n- Super Mario Bros/game.rom → Super Mario Bros 3/game.rom',
      );
      expect(mockRun).not.toHaveBeenCalled();
    });
  });

  describe('content-only', () => {
    it('returns raw diff when no renames', async () => {
      mockStagedFilesWithStatus.mockReturnValue([
        { name: 'src/app.js', status: 'modified' },
      ]);
      mockRun.mockReturnValue('diff --git a/src/app.js');

      const actual = await getDiff([]);

      expect(actual).toEqual('diff --git a/src/app.js');
    });

    it('handles filenames with spaces', async () => {
      mockStagedFilesWithStatus.mockReturnValue([
        { name: 'Super Mario Bros 3/save.bin', status: 'modified' },
      ]);
      mockRun.mockReturnValue('diff --git a/Super Mario Bros 3/save.bin');

      const actual = await getDiff([]);

      expect(actual).toEqual('diff --git a/Super Mario Bros 3/save.bin');
    });
  });

  describe('binary-only', () => {
    it('returns binary fallback when diffs are empty', async () => {
      mockStagedFilesWithStatus.mockReturnValue([
        { name: 'image.png', status: 'added' },
      ]);
      mockRun.mockReturnValue('');

      const actual = await getDiff([]);

      expect(actual).toEqual('Binary files added:\n- image.png');
    });

    it('handles binary filenames with spaces', async () => {
      mockStagedFilesWithStatus.mockReturnValue([
        { name: 'Super Mario Bros 3/cover.png', status: 'added' },
      ]);
      mockRun.mockReturnValue('');

      const actual = await getDiff([]);

      expect(actual).toEqual(
        'Binary files added:\n- Super Mario Bros 3/cover.png',
      );
    });
  });

  describe('mixed scenarios', () => {
    it('returns content diff + rename block', async () => {
      mockStagedFilesWithStatus.mockReturnValue([
        { name: 'src/app.js', status: 'modified' },
        { name: 'new.js', status: 'renamed', from: 'old.js', similarity: 100 },
      ]);
      mockRun.mockReturnValue('diff content');

      const actual = await getDiff([]);

      expect(actual).toEqual(
        'diff content\n\nFiles renamed:\n- old.js \u2192 new.js',
      );
    });

    it('returns rename block + binary block', async () => {
      mockStagedFilesWithStatus.mockReturnValue([
        { name: 'new.js', status: 'renamed', from: 'old.js', similarity: 100 },
        { name: 'image.png', status: 'added' },
      ]);
      mockRun.mockReturnValue('');

      const actual = await getDiff([]);

      expect(actual).toEqual(
        'Files renamed:\n- old.js \u2192 new.js\n\nBinary files added:\n- image.png',
      );
    });

    it('returns content + rename block + binary block', async () => {
      mockStagedFilesWithStatus.mockReturnValue([
        { name: 'src/app.js', status: 'modified' },
        { name: 'new.js', status: 'renamed', from: 'old.js', similarity: 100 },
        { name: 'image.png', status: 'added' },
      ]);
      // First call for modified file returns diff, second for binary returns empty
      mockRun.mockReturnValueOnce('diff content').mockReturnValueOnce('');

      const actual = await getDiff([]);

      expect(actual).toEqual(
        'diff content\n\nFiles renamed:\n- old.js \u2192 new.js\n\nBinary files added:\n- image.png',
      );
    });
  });

  describe('renames with < 100% similarity', () => {
    it('diffs files with similarity below 100', async () => {
      mockStagedFilesWithStatus.mockReturnValue([
        { name: 'new.js', status: 'renamed', from: 'old.js', similarity: 80 },
      ]);
      mockRun.mockReturnValue('diff of renamed file');

      const actual = await getDiff([]);

      expect(actual).toEqual('diff of renamed file');
    });
  });

  describe('size limit', () => {
    // Spaced words, so redactSecrets leaves the diff untouched
    const diffOfLength = (length) => {
      return `${'a '.repeat(length).slice(0, length - 1)}a`;
    };

    beforeEach(() => {
      mockStagedFilesWithStatus.mockReturnValue([
        { name: 'src/app.js', status: 'modified' },
      ]);
      vi.spyOn(__, 'getDiffStat').mockReturnValue('NOTE\n\n src/app.js | 9 +');
    });

    it('returns the full diff when it is under the limit', async () => {
      const diff = diffOfLength(15000);
      mockRun.mockReturnValue(diff);

      const actual = await getDiff(['yarn.lock']);

      expect(actual).toEqual(diff);
      expect(__.getDiffStat).not.toHaveBeenCalled();
    });

    it('returns the stat summary when the diff is over the limit', async () => {
      mockRun.mockReturnValue(diffOfLength(15001));

      const actual = await getDiff(['yarn.lock']);

      expect(actual).toEqual('NOTE\n\n src/app.js | 9 +');
      expect(__.getDiffStat).toHaveBeenCalledWith(['yarn.lock']);
    });

    it('redacts secrets in the stat summary', async () => {
      mockRun.mockReturnValue(diffOfLength(15001));
      const secret = 'a'.repeat(40);
      __.getDiffStat.mockReturnValue(`NOTE ${secret}`);

      const actual = await getDiff([]);

      expect(actual).not.toContain(secret);
    });

    describe('with many files', () => {
      const manyFiles = (count) => {
        return Array.from({ length: count }, (_value, index) => {
          return { name: `src/file-${index}.js`, status: 'modified' };
        });
      };
      const diffedNames = () => {
        return mockRun.mock.calls.map((call) => call[0].at(-1));
      };

      it('stops diffing later files once the limit is passed', async () => {
        mockStagedFilesWithStatus.mockReturnValue(manyFiles(30));
        mockRun.mockReturnValue(diffOfLength(2000));

        await getDiff([]);

        // 8 diffs to pass the limit, plus at most 8 already in flight
        expect(mockRun.mock.calls.length).toBeLessThanOrEqual(16);
        expect(diffedNames()).not.toContain('src/file-29.js');
      });

      it('returns the stat fallback after stopping early', async () => {
        mockStagedFilesWithStatus.mockReturnValue(manyFiles(30));
        mockRun.mockReturnValue(diffOfLength(2000));

        const actual = await getDiff(['yarn.lock']);

        expect(actual).toEqual('NOTE\n\n src/app.js | 9 +');
        expect(__.getDiffStat).toHaveBeenCalledWith(['yarn.lock']);
      });

      it('diffs every file when the total stays under the limit', async () => {
        mockStagedFilesWithStatus.mockReturnValue(manyFiles(30));
        mockRun.mockReturnValue(diffOfLength(100));

        const actual = await getDiff([]);

        expect(mockRun).toHaveBeenCalledTimes(30);
        expect(__.getDiffStat).not.toHaveBeenCalled();
        expect(actual).toEqual(Array(30).fill(diffOfLength(100)).join('\n'));
      });
    });
  });

  describe('filtering', () => {
    it('excludes files from all categories', async () => {
      mockStagedFilesWithStatus.mockReturnValue([
        { name: 'keep.js', status: 'modified' },
        { name: 'skip.js', status: 'modified' },
        { name: 'new.js', status: 'renamed', from: 'old.js', similarity: 100 },
        {
          name: 'skip-rename.js',
          status: 'renamed',
          from: 'old-skip.js',
          similarity: 100,
        },
      ]);
      mockRun.mockReturnValue('diff keep.js');

      const actual = await getDiff(['skip.js', 'skip-rename.js']);

      expect(actual).toEqual(
        'diff keep.js\n\nFiles renamed:\n- old.js \u2192 new.js',
      );
    });

    it('excludes files with spaces in filenames', async () => {
      mockStagedFilesWithStatus.mockReturnValue([
        { name: 'keep.js', status: 'modified' },
        { name: 'Super Mario Bros 3/skip.rom', status: 'modified' },
      ]);
      mockRun.mockReturnValue('diff keep.js');

      const actual = await getDiff(['Super Mario Bros 3/skip.rom']);

      expect(actual).toEqual('diff keep.js');
    });
  });

  describe('isSecretPath', () => {
    it.each([
      ['file in a secret folder', 'local/vorugal/secret/github.zsh', true],
      ['file at the root of a secret folder', 'secret/key.json', true],
      ['file nested deeper in a secret folder', 'a/secret/b/c.zsh', true],
      ['file outside any secret folder', 'local/vorugal/index.zsh', false],
      ['folder name only containing secret', 'secrets/key.json', false],
      ['file named secret', 'local/secret', false],
    ])('%s', (_name, path, expected) => {
      const actual = __.isSecretPath(path);
      expect(actual).toEqual(expected);
    });
  });

  describe('secret files', () => {
    it('lists secret files by name without diffing them', async () => {
      mockStagedFilesWithStatus.mockReturnValue([
        { name: 'keep.js', status: 'modified' },
        { name: 'local/vorugal/secret/github.zsh', status: 'modified' },
      ]);
      mockRun.mockReturnValue('diff keep.js');

      const actual = await getDiff([]);

      expect(actual).toEqual(
        'diff keep.js\n\nSecret files changed (content hidden):\n- local/vorugal/secret/github.zsh',
      );
      expect(mockRun).toHaveBeenCalledTimes(1);
      expect(mockRun).not.toHaveBeenCalledWith(
        expect.arrayContaining(['local/vorugal/secret/github.zsh']),
      );
    });

    it('hides secret files that are renamed or binary', async () => {
      mockStagedFilesWithStatus.mockReturnValue([
        {
          name: 'secret/new.zsh',
          status: 'renamed',
          from: 'index.zsh',
          similarity: 80,
        },
        { name: 'secret/db.sqlite', status: 'added' },
      ]);

      const actual = await getDiff([]);

      expect(actual).toEqual(
        'Secret files changed (content hidden):\n- secret/new.zsh\n- secret/db.sqlite',
      );
      expect(mockRun).not.toHaveBeenCalled();
    });
  });
});
