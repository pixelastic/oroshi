import path from 'node:path';
import { DatabaseSync } from 'node:sqlite';
import { mkdirp, read, remove, tmpDirectory } from 'firost';
import { __, buildReport } from '../buildReport.js';

describe('buildReport', () => {
  let directory;
  let databasePath;

  beforeEach(async () => {
    directory = tmpDirectory('buildReport');
    await mkdirp(directory);
    databasePath = path.join(directory, 'usage.sqlite');
    const database = new DatabaseSync(databasePath);
    database.exec(`
      CREATE TABLE sessions (uuid, title, cwd, branch, project, worktree, updated_ms);
      CREATE TABLE messages (key, session, subagent, model, at, input, output, cache_read, cache_write);
      CREATE TABLE tools (file, session, name, calls, estimated_tokens);
      INSERT INTO sessions VALUES ('s1', 'My session', '/w/a--b', 'b', 'a', 'b', 1);
      INSERT INTO sessions VALUES ('s2', 'Empty', NULL, NULL, 'unknown', 'main', 1);
      INSERT INTO messages VALUES ('k1', 's1', 0, 'm', '2026-11-20T10:00:00Z', 1, 10, 100, 1000);
      INSERT INTO messages VALUES ('k2', 's1', 1, 'm', '2026-11-20T11:00:00Z', 2, 20, 200, 2000);
      INSERT INTO messages VALUES ('k3', 's1', 0, 'm', '2026-11-21T09:00:00Z', 3, 30, 300, 3000);
      INSERT INTO tools VALUES ('f1', 's1', 'Read', 2, 50);
      INSERT INTO tools VALUES ('f2', 's1', 'Read', 1, 25);
      INSERT INTO tools VALUES ('f1', 's1', 'Bash', 1, 5);
    `);
    database.close();
  });
  afterEach(async () => {
    await remove(directory);
  });

  describe('buildPayload', () => {
    it('sums the usage of each session with its dates and tools', () => {
      const actual = __.buildPayload(databasePath).sessions;
      const expected = [
        {
          id: 's1',
          title: 'My session',
          project: 'a',
          worktree: 'b',
          branch: 'b',
          first: '2026-11-20T10:00:00Z',
          last: '2026-11-21T09:00:00Z',
          input: 6,
          output: 60,
          cacheRead: 600,
          cacheWrite: 6000,
          tools: [
            ['Read', 3, 75],
            ['Bash', 1, 5],
          ],
        },
      ];
      expect(actual).toEqual(expected);
    });

    it('sums the usage of each day, project and worktree', () => {
      const actual = __.buildPayload(databasePath).daily;
      const expected = [
        {
          day: '2026-11-20',
          project: 'a',
          worktree: 'b',
          input: 3,
          output: 30,
          cacheRead: 300,
          cacheWrite: 3000,
        },
        {
          day: '2026-11-21',
          project: 'a',
          worktree: 'b',
          input: 3,
          output: 30,
          cacheRead: 300,
          cacheWrite: 3000,
        },
      ];
      expect(actual).toEqual(expected);
    });
  });

  it('writes a page holding the data, safe inside a script tag', async () => {
    const htmlPath = path.join(directory, 'report.html');
    const database = new DatabaseSync(databasePath);
    database.exec("UPDATE sessions SET title = '</script>' WHERE uuid = 's1'");
    database.close();

    await buildReport(databasePath, htmlPath);

    const html = await read(htmlPath);
    expect(html).toContain('"id":"s1"');
    expect(html).not.toContain('</script>"');
    expect(html).not.toContain('__DATA__');
  });
});
