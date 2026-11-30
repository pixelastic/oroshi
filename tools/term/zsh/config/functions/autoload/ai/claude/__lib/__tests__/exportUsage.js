import path from 'node:path';
import { DatabaseSync } from 'node:sqlite';
import { _ } from 'golgoth';
import { mkdirp, remove, tmpDirectory, write } from 'firost';
import { __, exportUsage } from '../exportUsage.js';

describe('exportUsage', () => {
  let projectsDirectory;
  let databasePath;

  /**
   * Build a JSONL line of an assistant message
   * @param {string} id - Message id
   * @param {object} usage - Output tokens, and the other types
   * @param {object} [extra] - Fields of the line
   * @returns {string} The line
   */
  function message(id, usage, extra = {}) {
    return JSON.stringify({
      type: 'assistant',
      requestId: `req-${id}`,
      timestamp: '2026-11-20T10:00:00.000Z',
      cwd: '/w/worktrees/oroshi--feature',
      gitBranch: 'feature',
      message: {
        id,
        model: 'claude-sonnet-5-5',
        usage: {
          input_tokens: usage.input ?? 1,
          output_tokens: usage.output,
          cache_read_input_tokens: usage.cacheRead ?? 10,
          cache_creation_input_tokens: usage.cacheWrite ?? 100,
        },
      },
      ...extra,
    });
  }

  /**
   * Run a query on the exported database
   * @param {string} sql - Query to run
   * @returns {object[]} Rows
   */
  function query(sql) {
    const database = new DatabaseSync(databasePath);
    const rows = _.map(database.prepare(sql).all(), (row) => ({ ...row }));
    database.close();
    return rows;
  }

  beforeEach(async () => {
    projectsDirectory = tmpDirectory('exportUsage/projects');
    databasePath = path.join(tmpDirectory('exportUsage/db'), 'usage.sqlite');
    const folder = `${projectsDirectory}/-w-worktrees-oroshi--feature`;
    await write(
      [
        JSON.stringify({ type: 'ai-title', aiTitle: 'My session' }),
        message('m1', { output: 5 }),
        // Streamed twice: the highest output wins
        message('m1', { output: 7 }),
        message('m2', { output: 3 }),
      ].join('\n'),
      `${folder}/aaa.jsonl`,
    );
    await write(
      message('m3', { output: 2 }, { isSidechain: true }),
      `${folder}/aaa/subagents/agent-1.jsonl`,
    );
  });
  afterEach(async () => {
    await remove(path.dirname(projectsDirectory));
  });

  it('exports the sessions with their project and worktree', async () => {
    await exportUsage(databasePath, { projectsDirectory });

    const actual = query(
      'SELECT uuid, title, project, worktree, branch FROM sessions',
    );
    const expected = [
      {
        uuid: 'aaa',
        title: 'My session',
        project: 'oroshi',
        worktree: 'feature',
        branch: 'feature',
      },
    ];
    expect(actual).toEqual(expected);
  });

  it('exports each message once, sub-agents attributed to their session', async () => {
    await exportUsage(databasePath, { projectsDirectory });

    const actual = query(
      'SELECT session, output, subagent FROM messages ORDER BY output',
    );
    const expected = [
      { session: 'aaa', output: 2, subagent: 1 },
      { session: 'aaa', output: 3, subagent: 0 },
      { session: 'aaa', output: 7, subagent: 0 },
    ];
    expect(actual).toEqual(expected);
  });

  it('keeps a message copied by a resumed session on its first session', async () => {
    const folder = `${projectsDirectory}/-w-worktrees-oroshi--feature`;
    await write(message('m2', { output: 3 }), `${folder}/bbb.jsonl`);

    await exportUsage(databasePath, { projectsDirectory });

    const actual = query('SELECT session FROM messages WHERE output = 3');
    expect(actual).toEqual([{ session: 'aaa' }]);
  });

  it('exports everything again after a change of the export logic', async () => {
    await exportUsage(databasePath, { projectsDirectory });
    const database = new DatabaseSync(databasePath);
    database.exec('PRAGMA user_version = 1');
    database.close();

    const actual = await exportUsage(databasePath, { projectsDirectory });

    expect(actual).toEqual({ exported: 2, skipped: 0 });
  });

  it('skips the files that did not change since the last export', async () => {
    await exportUsage(databasePath, { projectsDirectory });
    const actual = await exportUsage(databasePath, { projectsDirectory });

    expect(actual).toEqual({ exported: 0, skipped: 2 });
  });

  it('exports the tool results of each file', async () => {
    const folder = `${projectsDirectory}/-w-worktrees-oroshi--feature`;
    await write(
      [
        JSON.stringify({
          message: {
            content: [{ type: 'tool_use', id: 't1', name: 'Read' }],
          },
        }),
        JSON.stringify({
          message: {
            content: [
              {
                type: 'tool_result',
                tool_use_id: 't1',
                content: 'x'.repeat(400),
              },
            ],
          },
        }),
      ].join('\n'),
      `${folder}/ccc.jsonl`,
    );

    await exportUsage(databasePath, { projectsDirectory });

    const actual = query("SELECT name, calls FROM tools WHERE session = 'ccc'");
    expect(actual).toEqual([{ name: 'Read', calls: 1 }]);
  });

  describe('repoRoot', () => {
    it.each([
      {
        title: 'a worktree is its own root',
        cwd: 'repo--feature',
        expected: 'repo--feature',
      },
      {
        title: 'a subfolder goes up to its repo',
        cwd: 'repo/tools/deep',
        expected: 'repo',
      },
      {
        title: 'a deleted subfolder goes up to its repo',
        cwd: 'repo/gone/deep',
        expected: 'repo',
      },
      {
        title: 'no repo keeps the folder',
        cwd: 'other/deep',
        expected: 'other/deep',
      },
    ])('$title', async ({ cwd, expected }) => {
      const root = tmpDirectory('exportUsage/repoRoot');
      await mkdirp(`${root}/repo/.git`);
      await mkdirp(`${root}/repo/tools/deep`);
      await mkdirp(`${root}/other/deep`);

      const actual = __.repoRoot(path.join(root, cwd));
      expect(actual).toEqual(path.join(root, expected));
      await remove(root);
    });
  });

  describe('projectOf', () => {
    beforeEach(() => {
      vi.spyOn(__, 'repoRoot').mockImplementation((cwd) => cwd);
    });

    it.each([
      {
        cwd: '/w/worktrees/oroshi--token-usage',
        expected: { project: 'oroshi', worktree: 'token-usage' },
      },
      {
        cwd: '/home/tim/.oroshi',
        expected: { project: 'oroshi', worktree: 'main' },
      },
      {
        cwd: '/w/plans/oroshi--token-usage',
        expected: { project: 'oroshi', worktree: 'token-usage' },
      },
      { cwd: undefined, expected: { project: 'unknown', worktree: 'main' } },
    ])('$cwd', ({ cwd, expected }) => {
      const actual = __.projectOf(cwd);
      expect(actual).toEqual(expected);
    });
  });
});
