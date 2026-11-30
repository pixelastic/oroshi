import { existsSync } from 'node:fs';
import { stat } from 'node:fs/promises';
import os from 'node:os';
import path from 'node:path';
import { DatabaseSync } from 'node:sqlite';
import { _, pMap } from 'golgoth';
import { glob, mkdirp } from 'firost';
import { attributeTools } from './attributeTools.js';
import { __ as titleHelpers } from './listSessions.js';
import { readSessionFile } from './readSessionFile.js';
import { readToolEntries } from './readToolEntries.js';
import { projectsDirectory as defaultDirectory } from './sessionFiles.js';

export let __;

// Bump it when the export logic changes, so the next run exports everything again
const SCHEMA_VERSION = 2;

const SCHEMA = `
  CREATE TABLE IF NOT EXISTS files (
    path TEXT PRIMARY KEY,
    mtime_ms INTEGER NOT NULL,
    size INTEGER NOT NULL
  );
  CREATE TABLE IF NOT EXISTS sessions (
    uuid TEXT PRIMARY KEY,
    title TEXT NOT NULL DEFAULT '',
    cwd TEXT,
    branch TEXT,
    project TEXT NOT NULL,
    worktree TEXT NOT NULL,
    updated_ms INTEGER NOT NULL
  );
  CREATE TABLE IF NOT EXISTS messages (
    key TEXT PRIMARY KEY,
    session TEXT NOT NULL,
    subagent INTEGER NOT NULL,
    model TEXT,
    at TEXT,
    input INTEGER NOT NULL,
    output INTEGER NOT NULL,
    cache_read INTEGER NOT NULL,
    cache_write INTEGER NOT NULL
  );
  CREATE INDEX IF NOT EXISTS messages_session ON messages (session);
  CREATE INDEX IF NOT EXISTS messages_at ON messages (at);
  CREATE TABLE IF NOT EXISTS tools (
    file TEXT NOT NULL,
    session TEXT NOT NULL,
    name TEXT NOT NULL,
    calls INTEGER NOT NULL,
    estimated_tokens INTEGER NOT NULL
  );
  CREATE INDEX IF NOT EXISTS tools_file ON tools (file);
  CREATE INDEX IF NOT EXISTS tools_session ON tools (session);
`;

/**
 * Export the raw token usage of all sessions into a SQLite file
 * Only the files that changed since the last export are read again
 * @param {string} databasePath - Absolute path of the SQLite file
 * @param {object} [options] - Options
 * @param {string} [options.projectsDirectory] - Folder holding the project
 * folders. Defaults to $CLAUDE_PROJECTS_DIR, then ~/.claude/projects
 * @returns {Promise<object>} The count of files `exported` and `skipped`
 */
export async function exportUsage(databasePath, options = {}) {
  await mkdirp(path.dirname(databasePath));
  const database = new DatabaseSync(databasePath);
  __.migrate(database);

  const known = _.chain(database.prepare('SELECT * FROM files').all())
    .keyBy('path')
    .value();
  const files = await __.listFiles(defaultDirectory(options));
  const changed = _.reject(files, (file) => {
    const previous = known[file.path];
    return previous?.mtime_ms === file.mtimeMs && previous?.size === file.size;
  });

  // Oldest first: a resumed session copies messages that belong to the first
  await pMap(changed, (file) => __.exportFile(database, file), {
    concurrency: 1,
  });
  database.close();

  return { exported: changed.length, skipped: files.length - changed.length };
}

__ = {
  /**
   * Create the tables, after dropping the ones of an older export logic
   * @param {DatabaseSync} database - Open database
   * @returns {void}
   */
  migrate(database) {
    const { user_version: version } = database
      .prepare('PRAGMA user_version')
      .get();
    if (version !== SCHEMA_VERSION) {
      _.each(['files', 'sessions', 'messages', 'tools'], (table) =>
        database.exec(`DROP TABLE IF EXISTS ${table}`),
      );
    }
    database.exec(SCHEMA);
    database.exec(`PRAGMA user_version = ${SCHEMA_VERSION}`);
  },

  /**
   * List the session files, sub-agent files included, oldest first
   * @param {string} directory - Folder holding the project folders
   * @returns {Promise<object[]>} Files, as { path, mtimeMs, size }
   */
  async listFiles(directory) {
    const paths = await glob([
      `${directory}/*/*.jsonl`,
      `${directory}/*/*/subagents/*.jsonl`,
    ]);
    const files = await pMap(paths, async (filepath) => {
      const { mtimeMs, size } = await stat(filepath);
      return { path: filepath, mtimeMs: Math.floor(mtimeMs), size };
    });
    return _.sortBy(files, ['mtimeMs', 'path']);
  },

  /**
   * Find the session a file belongs to
   * @param {string} file - Absolute path of a session or sub-agent file
   * @returns {object} The session uuid, and whether the file is a sub-agent's
   */
  sessionOf(file) {
    const isSubagent = _.includes(file, '/subagents/');
    const uuid = isSubagent
      ? path.basename(path.dirname(path.dirname(file)))
      : path.basename(file, '.jsonl');
    return { uuid, isSubagent };
  },

  /**
   * Find the Git repo or Worktree holding a working directory. Sessions can
   * start in a subfolder, or in a folder deleted since
   * @param {string} cwd - Working directory of a session
   * @returns {string} The closest folder with a .git, or the directory itself
   * when it is named like a Worktree, or when no folder has one
   */
  repoRoot(cwd) {
    if (_.includes(path.basename(cwd), '--')) {
      return cwd;
    }
    let current = cwd;
    while (current !== path.dirname(current) && current !== os.homedir()) {
      if (existsSync(path.join(current, '.git'))) {
        return current;
      }
      current = path.dirname(current);
    }
    return cwd;
  },

  /**
   * Find the project and Worktree of a working directory
   * Worktrees are named `<repo>--<branch>`, the Git Repo Main has no suffix
   * @param {string} [cwd] - Working directory of a session
   * @returns {object} The project, and the name of the worktree
   */
  projectOf(cwd) {
    if (!cwd) {
      return { project: 'unknown', worktree: 'main' };
    }
    const [repo, ...branch] = path.basename(__.repoRoot(cwd)).split('--');
    return {
      project: _.trimStart(repo, '.') || 'unknown',
      worktree: branch.join('--') || 'main',
    };
  },

  /**
   * Replace the rows of a file in the database
   * @param {DatabaseSync} database - Open database
   * @param {object} file - A file, as { path, mtimeMs, size }
   * @returns {Promise<void>} Resolves when the file is stored
   */
  async exportFile(database, file) {
    const { uuid, isSubagent } = __.sessionOf(file.path);
    const messages = await readSessionFile(file.path);
    const tools = attributeTools(await readToolEntries(file.path));
    // Sub-agent files hold no title: their session file does
    const title = isSubagent ? '' : await titleHelpers.readTitle(file.path);
    const first = _.find(messages, 'cwd');

    database.exec('BEGIN');
    __.storeSession(database, {
      uuid,
      title,
      cwd: first?.cwd,
      branch: first?.branch,
      updatedMs: file.mtimeMs,
    });
    _.each(messages, (message) =>
      __.storeMessage(database, uuid, isSubagent, message),
    );
    database.prepare('DELETE FROM tools WHERE file = ?').run(file.path);
    _.each(tools, (tool) =>
      database
        .prepare('INSERT INTO tools VALUES (?, ?, ?, ?, ?)')
        .run(file.path, uuid, tool.name, tool.calls, tool.estimatedTokens),
    );
    database
      .prepare('INSERT OR REPLACE INTO files VALUES (?, ?, ?)')
      .run(file.path, file.mtimeMs, file.size);
    database.exec('COMMIT');
  },

  /**
   * Insert a session, or fill the fields an earlier file left empty
   * @param {DatabaseSync} database - Open database
   * @param {object} session - uuid, title, cwd, branch and updatedMs
   * @returns {void}
   */
  storeSession(database, session) {
    const { project, worktree } = __.projectOf(session.cwd);
    database
      .prepare(
        `INSERT INTO sessions (uuid, title, cwd, branch, project, worktree, updated_ms)
         VALUES (?, ?, ?, ?, ?, ?, ?)
         ON CONFLICT (uuid) DO UPDATE SET
           title = COALESCE(NULLIF(excluded.title, ''), title),
           cwd = COALESCE(cwd, excluded.cwd),
           branch = COALESCE(branch, excluded.branch),
           project = CASE WHEN cwd IS NULL THEN excluded.project ELSE project END,
           worktree = CASE WHEN cwd IS NULL THEN excluded.worktree ELSE worktree END,
           updated_ms = MAX(updated_ms, excluded.updated_ms)`,
      )
      .run(
        session.uuid,
        session.title,
        session.cwd ?? null,
        session.branch ?? null,
        project,
        worktree,
        session.updatedMs,
      );
  },

  /**
   * Insert a message. One already stored keeps its session, and takes the
   * usage of the copy that has the highest output
   * @param {DatabaseSync} database - Open database
   * @param {string} session - Uuid of the session
   * @param {boolean} isSubagent - True for a message of a sub-agent file
   * @param {object} message - A message of readSessionFile
   * @returns {void}
   */
  storeMessage(database, session, isSubagent, message) {
    const { usage } = message;
    database
      .prepare(
        `INSERT INTO messages VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)
         ON CONFLICT (key) DO UPDATE SET
           input = excluded.input,
           output = excluded.output,
           cache_read = excluded.cache_read,
           cache_write = excluded.cache_write
         WHERE excluded.output > messages.output`,
      )
      .run(
        message.key,
        session,
        isSubagent ? 1 : 0,
        message.model ?? null,
        message.at ?? null,
        usage.input,
        usage.output,
        usage.cacheRead,
        usage.cacheWrite,
      );
  },
};
