import os from 'node:os';
import path from 'node:path';
import { _, pMap } from 'golgoth';
import { glob } from 'firost';
import { readSessionFile } from './readSessionFile.js';

export let __;

/**
 * Sum the token usage of one session, sub-agents included
 * @param {string} sessionId - Session uuid
 * @param {object} [options] - Options
 * @param {string} [options.projectsDirectory] - Folder holding the project
 * folders. Defaults to $CLAUDE_PROJECTS_DIR, then ~/.claude/projects
 * @returns {object} Totals: input, output, cacheRead and cacheWrite
 * @throws {Error} When no file matches the session id
 */
export async function summarizeUsage(sessionId, options = {}) {
  const projectsDirectory =
    options.projectsDirectory ||
    process.env.CLAUDE_PROJECTS_DIR ||
    path.join(os.homedir(), '.claude', 'projects');

  const files = await __.listFiles(sessionId, projectsDirectory);
  if (_.isEmpty(files)) {
    throw new Error(`Unknown session: ${sessionId}`);
  }

  const parsed = await pMap(files, (file) => readSessionFile(file), {
    concurrency: 10,
  });

  // Resumed sessions copy earlier history across files
  const messages = _.chain(parsed)
    .flatten()
    .groupBy('key')
    .map((group) => _.maxBy(group, 'usage.output'))
    .value();

  return __.sumUsage(messages);
}

__ = {
  /**
   * List the session file and its sub-agent files
   * @param {string} sessionId - Session uuid
   * @param {string} projectsDirectory - Folder holding the project folders
   * @returns {string[]} Absolute file paths
   */
  async listFiles(sessionId, projectsDirectory) {
    // Reject ids that would act as a glob pattern
    if (!/^[\w-]+$/.test(sessionId)) {
      return [];
    }
    return await glob([
      `${projectsDirectory}/*/${sessionId}.jsonl`,
      `${projectsDirectory}/*/${sessionId}/subagents/*.jsonl`,
    ]);
  },

  /**
   * Sum the four token types
   * @param {object[]} messages - Messages with usage
   * @returns {object} Sum of each token type
   */
  sumUsage(messages) {
    return {
      input: _.sumBy(messages, 'usage.input'),
      output: _.sumBy(messages, 'usage.output'),
      cacheRead: _.sumBy(messages, 'usage.cacheRead'),
      cacheWrite: _.sumBy(messages, 'usage.cacheWrite'),
    };
  },
};
