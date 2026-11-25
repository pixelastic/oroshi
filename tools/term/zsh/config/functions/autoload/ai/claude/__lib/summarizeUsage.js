import { _, pMap } from 'golgoth';
import { readSessionFile } from './readSessionFile.js';
import { resolveScope } from './resolveScope.js';

export let __;

/**
 * Sum the token usage of a scope, sub-agents included
 * @param {string} scope - Kind of scope: "session", "worktree" or "project"
 * @param {string} id - Session uuid, path of a Worktree, or Repo Name
 * @param {object} [options] - Options, passed to resolveScope
 * @returns {object} Totals: input, output, cacheRead and cacheWrite
 * @throws {Error} When the scope has no session files
 */
export async function summarizeUsage(scope, id, options = {}) {
  const files = await resolveScope(scope, id, options);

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
