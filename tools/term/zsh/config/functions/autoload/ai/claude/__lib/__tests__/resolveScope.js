import path from 'node:path';
import { _ } from 'golgoth';
import { remove, tmpDirectory, write } from 'firost';
import { __, resolveScope } from '../resolveScope.js';

describe('resolveScope', () => {
  let projectsDirectory;
  const mainPath = '/home/tim/.oroshi';
  const worktreePath = '/home/tim/worktrees/oroshi--feature';
  const otherWorktreePath = '/home/tim/worktrees/oroshi--other';
  const emptyWorktreePath = '/home/tim/worktrees/oroshi--empty';
  const planPath = '/home/tim/plans/oroshi--feature';
  const mainPlanPath = '/home/tim/plans/oroshi';
  const emptyPlanPath = '/home/tim/plans/oroshi--empty';

  /**
   * Write an empty session file in the project folder of a directory
   * @param {string} folder - Name of the project folder
   * @param {string} file - Path of the file, relative to the folder
   * @returns {string} Absolute path of the written file
   */
  async function writeSession(folder, file) {
    const filepath = path.join(projectsDirectory, folder, file);
    await write('{}', filepath);
    return filepath;
  }

  beforeEach(async () => {
    projectsDirectory = tmpDirectory('resolveScope');
    vi.spyOn(__, 'isWorktree').mockImplementation(
      (directory) => !_.includes(['/home/tim', '/tmp/nothing'], directory),
    );
    vi.spyOn(__, 'planDirectory').mockImplementation(
      (directory) =>
        ({
          [mainPath]: mainPlanPath,
          [worktreePath]: planPath,
          [otherWorktreePath]: '/home/tim/plans/oroshi--other',
          [emptyWorktreePath]: emptyPlanPath,
        })[directory],
    );
  });
  afterEach(async () => {
    vi.unstubAllEnvs();
    await remove(projectsDirectory);
  });

  describe('worktree', () => {
    let files;
    beforeEach(async () => {
      files = {
        worktree: await writeSession(
          '-home-tim-worktrees-oroshi--feature',
          'a.jsonl',
        ),
        plan: await writeSession('-home-tim-plans-oroshi--feature', 'b.jsonl'),
        subagent: await writeSession(
          '-home-tim-worktrees-oroshi--feature',
          'a/subagents/agent-1.jsonl',
        ),
        planSubagent: await writeSession(
          '-home-tim-plans-oroshi--feature',
          'b/subagents/agent-2.jsonl',
        ),
        other: await writeSession(
          '-home-tim-worktrees-oroshi--other',
          'c.jsonl',
        ),
        main: await writeSession('-home-tim--oroshi', 'd.jsonl'),
        mainPlan: await writeSession('-home-tim-plans-oroshi', 'e.jsonl'),
      };
    });

    it('includes the sessions of the worktree and of its plan directory', async () => {
      const actual = await resolveScope('worktree', worktreePath, {
        projectsDirectory,
      });
      const expected = _.sortBy([
        files.worktree,
        files.plan,
        files.subagent,
        files.planSubagent,
      ]);
      expect(_.sortBy(actual)).toEqual(expected);
    });

    it('excludes the sessions of another worktree of the same repo', async () => {
      const actual = await resolveScope('worktree', worktreePath, {
        projectsDirectory,
      });
      expect(actual).not.toContain(files.other);
    });

    it('resolves the git repo main as a worktree', async () => {
      const actual = await resolveScope('worktree', mainPath, {
        projectsDirectory,
      });
      const expected = _.sortBy([files.main, files.mainPlan]);
      expect(_.sortBy(actual)).toEqual(expected);
    });

    it('reads the projects folder from CLAUDE_PROJECTS_DIR by default', async () => {
      vi.stubEnv('CLAUDE_PROJECTS_DIR', projectsDirectory);
      const actual = await resolveScope('worktree', mainPath);
      expect(actual).toHaveLength(2);
    });

    it.each([
      {
        title: 'a path that is not a worktree',
        input: '/tmp/nothing',
        expected: 'Not a worktree: /tmp/nothing',
      },
      {
        title: 'a worktree with no sessions',
        input: emptyWorktreePath,
        expected: `No sessions found for: ${emptyWorktreePath}`,
      },
    ])('throws for $title', async ({ input, expected }) => {
      let actual = null;
      try {
        await resolveScope('worktree', input, { projectsDirectory });
      } catch (error) {
        actual = error;
      }
      expect(actual).toHaveProperty('message', expected);
    });
  });

  it('throws for an unknown scope kind', async () => {
    let actual = null;
    try {
      await resolveScope('galaxy', 'x', { projectsDirectory });
    } catch (error) {
      actual = error;
    }
    expect(actual).toHaveProperty('message', 'Unknown scope: galaxy');
  });
});
