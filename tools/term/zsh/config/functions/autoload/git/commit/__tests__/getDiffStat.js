import { MAX_DIFF_CHARS } from '../__lib/config.js';
import { __, getDiffStat } from '../__lib/getDiffStat.js';

describe('getDiffStat', () => {
  let mockRun;

  beforeEach(() => {
    mockRun = vi.fn();
    vi.spyOn(__, 'getRepo').mockReturnValue({ run: mockRun });
    mockRun.mockReturnValue(' src/app.js | 4 ++--\n 1 file changed');
  });

  it('returns the note followed by the stat summary', async () => {
    const actual = await getDiffStat([]);

    const expected = [
      'The diff is too large to include in full.',
      'The `git diff --stat` summary follows.',
      'Infer the change from the file paths and line counts.',
    ]
      .join(' ')
      .concat('\n\n src/app.js | 4 ++--\n 1 file changed');
    expect(actual).toEqual(expected);
  });

  describe('when the stat summary exceeds the limit', () => {
    const totalLine = ' 3000 files changed, 9000 insertions(+)';
    let actual;
    let body;

    beforeEach(async () => {
      const fileLines = Array.from(
        { length: 3000 },
        (_value, index) => ` src/file-${index}.js | 3 +++`,
      );
      mockRun.mockReturnValue([...fileLines, totalLine].join('\n'));

      actual = await getDiffStat([]);
      body = actual.split('\n\n').slice(1).join('\n\n');
    });

    it('truncates the file lines to the limit', () => {
      const lines = body.split('\n');
      const fileText = lines.slice(0, -1).join('\n');
      expect(fileText.length).toBeLessThanOrEqual(MAX_DIFF_CHARS);
      expect(lines).toContain(' src/file-0.js | 3 +++');
      expect(lines).not.toContain(' src/file-2999.js | 3 +++');
    });

    it('ends with the total line', () => {
      expect(actual.endsWith(`\n${totalLine}`)).toEqual(true);
    });

    it('cuts on a whole line', () => {
      const lines = body.split('\n').slice(0, -1);
      const allWhole = lines.every((line) =>
        /^ src\/file-\d+\.js \| 3 \+\+\+$/.test(line),
      );
      expect(allWhole).toEqual(true);
    });
  });

  it.each([
    {
      title: 'follows renames and leaves nothing out',
      input: [],
      expected: ['diff', '--cached', '--stat=200', '-M', '--', '.'],
    },
    {
      title: 'leaves excluded files out',
      input: ['yarn.lock'],
      expected: [
        'diff',
        '--cached',
        '--stat=200',
        '-M',
        '--',
        '.',
        ':(exclude)yarn.lock',
      ],
    },
  ])('$title', async ({ input, expected }) => {
    await getDiffStat(input);

    const [actual] = mockRun.mock.calls[0];
    expect(actual).toEqual(expected);
  });
});
