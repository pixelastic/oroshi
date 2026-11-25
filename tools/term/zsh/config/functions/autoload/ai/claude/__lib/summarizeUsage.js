import { _, pMap } from 'golgoth';
import { attributeTools } from './attributeTools.js';
import { readSessionFile } from './readSessionFile.js';
import { readToolEntries } from './readToolEntries.js';
import { resolveScope } from './resolveScope.js';

export let __;

/**
 * Sum the token usage of a scope, sub-agents included
 * @param {string} scope - Kind of scope: "session", "worktree" or "project"
 * @param {string} id - Session uuid, path of a Worktree, or Repo Name
 * @param {object} [options] - Options, passed to resolveScope. With
 * `tools: true`, the totals also hold the estimated tokens of each tool
 * @returns {object} Totals: input, output, cacheRead and cacheWrite, and tools
 * when requested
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

  const totals = __.sumUsage(messages);
  if (!options.tools) {
    return totals;
  }

  const entries = await pMap(files, (file) => readToolEntries(file), {
    concurrency: 10,
  });
  return { ...totals, tools: attributeTools(_.flatten(entries)) };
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
