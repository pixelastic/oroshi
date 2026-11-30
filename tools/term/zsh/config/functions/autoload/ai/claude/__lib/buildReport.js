import path from 'node:path';
import { DatabaseSync } from 'node:sqlite';
import { fileURLToPath } from 'node:url';
import { _ } from 'golgoth';
import { read, write } from 'firost';

export let __;

const TEMPLATE = path.join(
  path.dirname(fileURLToPath(import.meta.url)),
  'reportTemplate.html',
);

/**
 * Build a self-contained HTML page visualizing the exported usage
 * @param {string} databasePath - Absolute path of the SQLite file
 * @param {string} htmlPath - Absolute path of the page to write
 * @returns {Promise<void>} Resolves when the page is written
 */
export async function buildReport(databasePath, htmlPath) {
  const template = await read(TEMPLATE);
  const payload = __.buildPayload(databasePath);
  // "<" is escaped so no title can close the script tag holding the data
  const json = JSON.stringify(payload).replaceAll('<', '\\u003c');
  await write(
    template.replace('__DATA__', () => json),
    htmlPath,
  );
}

__ = {
  /**
   * Read the sessions and the daily usage of the database
   * @param {string} databasePath - Absolute path of the SQLite file
   * @returns {object} The `sessions`, each with its totals and tools, and the
   * `daily` usage by day, project and worktree
   */
  buildPayload(databasePath) {
    const database = new DatabaseSync(databasePath, { readOnly: true });
    const rows = (sql) =>
      _.map(database.prepare(sql).all(), (row) => ({ ...row }));

    const tools = _.groupBy(
      rows(`SELECT session, name, SUM(calls) AS calls,
                   SUM(estimated_tokens) AS tokens
            FROM tools GROUP BY session, name
            ORDER BY tokens DESC`),
      'session',
    );
    const sessions = _.map(
      rows(`SELECT s.uuid AS id, s.title, s.project, s.worktree, s.branch,
                   MIN(m.at) AS first, MAX(m.at) AS last,
                   SUM(m.input) AS input, SUM(m.output) AS output,
                   SUM(m.cache_read) AS cacheRead,
                   SUM(m.cache_write) AS cacheWrite
            FROM sessions s JOIN messages m ON m.session = s.uuid
            GROUP BY s.uuid ORDER BY last DESC`),
      (session) => ({
        ...session,
        tools: _.map(tools[session.id], (tool) => [
          tool.name,
          tool.calls,
          tool.tokens,
        ]),
      }),
    );
    const daily = rows(
      `SELECT substr(m.at, 1, 10) AS day, s.project, s.worktree,
              SUM(m.input) AS input, SUM(m.output) AS output,
              SUM(m.cache_read) AS cacheRead,
              SUM(m.cache_write) AS cacheWrite
       FROM messages m JOIN sessions s ON s.uuid = m.session
       WHERE m.at IS NOT NULL
       GROUP BY day, s.project, s.worktree ORDER BY day`,
    );

    database.close();
    return { sessions, daily };
  },
};
