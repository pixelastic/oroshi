import path from 'node:path';
import { _, pMap } from 'golgoth';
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

  describe('project', () => {
    let files;
    beforeEach(async () => {
      vi.stubEnv('OROSHI_FOLDER_WORKTREES', '/home/tim/worktrees');
      vi.spyOn(__, 'projectMain').mockImplementation((name) =>
        name === 'oroshi' ? mainPath : null,
      );
      vi.spyOn(__, 'linkedWorktrees').mockReturnValue([
        worktreePath,
        otherWorktreePath,
      ]);
      files = {
        main: await writeSession('-home-tim--oroshi', 'a.jsonl'),
        mainPlan: await writeSession('-home-tim-plans-oroshi', 'b.jsonl'),
        feature: await writeSession(
          '-home-tim-worktrees-oroshi--feature',
          'c.jsonl',
        ),
        other: await writeSession(
          '-home-tim-worktrees-oroshi--other',
          'd/subagents/agent-1.jsonl',
        ),
        deleted: await writeSession(
          '-home-tim-worktrees-oroshi--deleted',
          'e.jsonl',
        ),
        deletedPlan: await writeSession(
          '-home-tim-plans-oroshi--deleted',
          'f.jsonl',
        ),
        lookalike: await writeSession(
          '-home-tim-worktrees-oroshi-extra--x',
          'g.jsonl',
        ),
      };
    });

    it('sums the git repo main, the linked worktrees and the deleted worktrees', async () => {
      const actual = await resolveScope('project', 'oroshi', {
        projectsDirectory,
      });
      const expected = _.chain(files).omit('lookalike').sortBy().value();
      expect(_.sortBy(actual)).toEqual(expected);
    });

    it('adds up the files of the main and of the linked worktrees', async () => {
      const project = await resolveScope('project', 'oroshi', {
        projectsDirectory,
      });
      const parts = await pMap(
        [mainPath, worktreePath, otherWorktreePath],
        (directory) =>
          resolveScope('worktree', directory, { projectsDirectory }),
      );
      const expected = _.chain(project)
        .without(files.deleted, files.deletedPlan)
        .sortBy()
        .value();
      expect(_.chain(parts).flatten().sortBy().value()).toEqual(expected);
    });

    it('does not mix in a repo whose name starts with the same letters', async () => {
      const actual = await resolveScope('project', 'oroshi', {
        projectsDirectory,
      });
      expect(actual).not.toContain(files.lookalike);
    });

    it('scans only the worktrees store when the project has no git repo main', async () => {
      vi.spyOn(__, 'projectMain').mockReturnValue(null);
      const actual = await resolveScope('project', 'oroshi', {
        projectsDirectory,
      });
      const expected = _.sortBy([files.deleted, files.feature, files.other]);
      expect(_.sortBy(actual)).toEqual(expected);
    });

    it.each([
      {
        title: 'a name that matches nothing',
        input: 'galaxy',
        expected: 'Unknown project: galaxy',
      },
      {
        title: 'a name that would act as a glob pattern',
        input: '*',
        expected: 'Unknown project: *',
      },
    ])('throws for $title', async ({ input, expected }) => {
      let actual = null;
      try {
        await resolveScope('project', input, { projectsDirectory });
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
