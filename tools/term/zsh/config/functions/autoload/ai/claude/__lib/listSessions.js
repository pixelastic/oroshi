import { createReadStream } from 'node:fs';
import { stat } from 'node:fs/promises';
import path from 'node:path';
import readline from 'node:readline';
import { _, pMap } from 'golgoth';
import { resolveScope } from './resolveScope.js';

export let __;

/**
 * List the sessions of a Worktree, each with a short title
 * @param {string} worktreePath - Path of the Worktree
 * @param {object} [options] - Options, passed to resolveScope
 * @returns {Promise<object[]>} Sessions, as { uuid, title, timestamp }, the
 * newest first. Sub-agent files are not sessions
 */
export async function listSessions(worktreePath, options = {}) {
  const files = await __.resolveFiles(worktreePath, options);
  const sessionFiles = _.reject(files, (file) =>
    _.includes(file, '/subagents/'),
  );

  const sessions = await pMap(sessionFiles, async (file) => ({
    uuid: path.basename(file, '.jsonl'),
    title: await __.readTitle(file),
    timestamp: (await stat(file)).mtimeMs,
  }));
  return _.orderBy(sessions, 'timestamp', 'desc');
}

__ = {
  /**
   * List the session files of a Worktree
   * @param {string} worktreePath - Path of the Worktree
   * @param {object} options - Options, passed to resolveScope
   * @returns {Promise<string[]>} Absolute file paths
   */
  resolveFiles(worktreePath, options) {
    return resolveScope('worktree', worktreePath, options);
  },

  /**
   * Read the title Claude Code gave to a session
   * @param {string} file - Absolute path to a JSONL session file
   * @returns {Promise<string>} The last ai-title of the file, or its first
   * prompt when it has none
   */
  async readTitle(file) {
    const stream = readline.createInterface({
      input: createReadStream(file),
      crlfDelay: Infinity,
    });

    let title = '';
    let firstPrompt = '';
    for await (const raw of stream) {
      // Most lines are neither title nor prompt: skip their costly parsing
      if (_.includes(raw, '"ai-title"')) {
        title = __.parseLine(raw).aiTitle ?? title;
      } else if (!firstPrompt && _.includes(raw, '"type":"user"')) {
        firstPrompt = __.promptText(__.parseLine(raw));
      }
    }
    return title || firstPrompt;
  },

  /**
   * Parse a JSON line, ignoring the broken ones
   * @param {string} raw - A JSONL line
   * @returns {object} The entry, empty when the line is broken
   */
  parseLine(raw) {
    try {
      return JSON.parse(raw);
    } catch {
      return {};
    }
  },

  /**
   * Extract the text of a user entry
   * @param {object} entry - A user entry of a session file
   * @returns {string} The text, on one line
   */
  promptText(entry) {
    const content = entry.message?.content;
    const text = _.isString(content)
      ? content
      : _.chain(content).filter({ type: 'text' }).map('text').join(' ').value();
    return _.chain(text).trim().replace(/\s+/g, ' ').value();
  },
};
