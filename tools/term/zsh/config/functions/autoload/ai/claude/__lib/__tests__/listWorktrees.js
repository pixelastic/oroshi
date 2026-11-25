import { __, listWorktrees } from '../listWorktrees.js';

describe('listWorktrees', () => {
  beforeEach(() => {
    vi.spyOn(__, 'linkedPaths').mockReturnValue([
      '/store/repo--feature',
      '/store/repo--empty',
    ]);
  });

  it('lists the Git Repo Main first, then its Worktrees, each with its session count', async () => {
    vi.spyOn(__, 'resolveFiles').mockImplementation((worktreePath) => {
      const files = {
        '/code/repo': ['/p/a.jsonl'],
        '/store/repo--feature': ['/p/b.jsonl', '/p/c.jsonl'],
        '/store/repo--empty': [],
      };
      return files[worktreePath];
    });

    const actual = await listWorktrees('/code/repo');
    const expected = [
      { path: '/code/repo', name: 'repo', sessionCount: 1 },
      { path: '/store/repo--feature', name: 'repo--feature', sessionCount: 2 },
      { path: '/store/repo--empty', name: 'repo--empty', sessionCount: 0 },
    ];
    expect(actual).toEqual(expected);
  });

  it('does not count sub-agent files as sessions', async () => {
    vi.spyOn(__, 'linkedPaths').mockReturnValue([]);
    vi.spyOn(__, 'resolveFiles').mockReturnValue([
      '/p/a.jsonl',
      '/p/a/subagents/agent-1.jsonl',
    ]);

    const actual = await listWorktrees('/code/repo');
    const expected = [{ path: '/code/repo', name: 'repo', sessionCount: 1 }];
    expect(actual).toEqual(expected);
  });

  it('counts zero sessions for a Worktree that resolveScope rejects', async () => {
    vi.spyOn(__, 'linkedPaths').mockReturnValue([]);
    vi.spyOn(__, 'resolveFiles').mockImplementation(() => {
      throw new Error('No sessions found for: /code/repo');
    });

    const actual = await listWorktrees('/code/repo');
    const expected = [{ path: '/code/repo', name: 'repo', sessionCount: 0 }];
    expect(actual).toEqual(expected);
  });
});
