import { __, listProjects } from '../listProjects.js';

describe('listProjects', () => {
  const registered = [
    { name: 'oroshi', path: '/home/tim/.oroshi' },
    { name: 'firost', path: '/home/tim/projects/firost' },
    { name: 'unused', path: '/home/tim/projects/unused' },
  ];

  beforeEach(() => {
    vi.spyOn(__, 'folderNames').mockReturnValue([
      '-home-tim--oroshi',
      '-home-tim-projects-firost',
      '-home-tim-projects-firost-docs',
    ]);
  });

  it('lists each project with sessions, with its session count', async () => {
    vi.spyOn(__, 'resolveFiles').mockImplementation((name) => {
      const files = {
        oroshi: ['/p/a.jsonl', '/p/b.jsonl'],
        firost: ['/p/c.jsonl'],
      };
      return files[name];
    });

    const actual = await listProjects(registered);
    const expected = [
      { name: 'firost', path: '/home/tim/projects/firost', sessionCount: 1 },
      { name: 'oroshi', path: '/home/tim/.oroshi', sessionCount: 2 },
    ];
    expect(actual).toEqual(expected);
  });

  it('does not resolve a project that has no matching folder', async () => {
    const resolveFiles = vi
      .spyOn(__, 'resolveFiles')
      .mockReturnValue(['/p/a.jsonl']);

    await listProjects(registered);

    const actual = resolveFiles.mock.calls.map(([name]) => name);
    expect(actual).not.toContain('unused');
  });

  it('ignores a project without a path', async () => {
    const resolveFiles = vi
      .spyOn(__, 'resolveFiles')
      .mockReturnValue(['/p/a.jsonl']);

    await listProjects([{ name: 'algolia', path: '' }]);

    expect(resolveFiles).not.toHaveBeenCalled();
  });

  it('finds the folders of deleted Worktrees through the Worktrees store', async () => {
    vi.stubEnv('OROSHI_FOLDER_WORKTREES', '/home/tim/worktrees');
    vi.spyOn(__, 'folderNames').mockReturnValue([
      '-home-tim-worktrees-lonely--feature',
    ]);
    vi.spyOn(__, 'resolveFiles').mockReturnValue(['/p/a.jsonl']);

    const actual = await listProjects([
      { name: 'lonely', path: '/home/tim/projects/lonely' },
    ]);
    const expected = [
      { name: 'lonely', path: '/home/tim/projects/lonely', sessionCount: 1 },
    ];
    expect(actual).toEqual(expected);
  });

  it('does not count sub-agent files as sessions', async () => {
    vi.spyOn(__, 'resolveFiles').mockReturnValue([
      '/p/a.jsonl',
      '/p/a/subagents/agent-1.jsonl',
    ]);

    const actual = await listProjects(registered);
    expect(actual).toHaveProperty('0.sessionCount', 1);
  });

  it('skips a project that resolveScope rejects', async () => {
    vi.spyOn(__, 'resolveFiles').mockImplementation((name) => {
      if (name === 'oroshi') {
        throw new Error('Unknown project: oroshi');
      }
      return ['/p/a.jsonl'];
    });

    const actual = await listProjects(registered);
    const expected = ['firost'];
    expect(actual.map(({ name }) => name)).toEqual(expected);
  });
});
