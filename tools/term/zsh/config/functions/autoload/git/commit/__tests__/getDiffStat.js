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
