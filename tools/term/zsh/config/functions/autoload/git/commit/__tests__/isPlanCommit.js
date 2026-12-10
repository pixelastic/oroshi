import { isPlanCommit } from '../__lib/isPlanCommit.js';

describe('isPlanCommit', () => {
  beforeEach(() => {
    vi.stubEnv('OROSHI_FOLDER_PLANS', '/plans');
  });
  afterEach(() => {
    vi.unstubAllEnvs();
  });

  it.each([
    {
      title: 'PRD.md staged in a plan',
      repoPath: '/plans/my-plan',
      stagedFiles: [{ name: 'PRD.md' }, { name: 'state.json' }],
      expected: true,
    },
    {
      title: 'PRD.md staged outside the plans directory',
      repoPath: '/code/my-repo',
      stagedFiles: [{ name: 'PRD.md' }],
      expected: false,
    },
    {
      title: 'PRD.md staged in a sibling of the plans directory',
      repoPath: '/plans-other/my-plan',
      stagedFiles: [{ name: 'PRD.md' }],
      expected: false,
    },
    {
      title: 'PRD.md not staged in a plan',
      repoPath: '/plans/my-plan',
      stagedFiles: [{ name: 'GUIDANCE.md' }],
      expected: false,
    },
  ])('$title', ({ repoPath, stagedFiles, expected }) => {
    const actual = isPlanCommit(repoPath, stagedFiles);

    expect(actual).toEqual(expected);
  });

  it('returns false when OROSHI_FOLDER_PLANS is not set', () => {
    vi.stubEnv('OROSHI_FOLDER_PLANS', '');

    const actual = isPlanCommit('/plans/my-plan', [{ name: 'PRD.md' }]);

    expect(actual).toEqual(false);
  });
});
