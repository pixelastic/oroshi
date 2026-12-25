import { remove, tmpDirectory, write } from 'firost';
import { getCommitHint } from '../getCommitHint.js';
import { __ } from '../getPlanDir.js';

describe('getCommitHint', () => {
  let planDirectory;

  beforeEach(() => {
    planDirectory = tmpDirectory('commit-hint');
    vi.spyOn(__, 'run').mockReturnValue({ stdout: `${planDirectory}\n` });
  });

  afterEach(async () => {
    await remove(planDirectory);
  });

  it('returns hint content when COMMIT_HINT.md exists', async () => {
    await write('hint content', `${planDirectory}/COMMIT_HINT.md`);

    const actual = await getCommitHint();

    expect(actual).toEqual('hint content');
  });

  it('returns false when not in a ralph worktree', async () => {
    vi.spyOn(__, 'run').mockImplementation(() => {
      throw new Error('not a worktree');
    });

    const actual = await getCommitHint();

    expect(actual).toEqual(false);
  });

  it('returns false when COMMIT_HINT.md does not exist', async () => {
    const actual = await getCommitHint();

    expect(actual).toEqual(false);
  });
});
