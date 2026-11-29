import { _ } from 'golgoth';
import { MAX_DIFF_CHARS, getRepo } from './config.js';

export let __;

const NOTE = [
  'The diff is too large to include in full.',
  'The `git diff --stat` summary follows.',
  'Infer the change from the file paths and line counts.',
].join(' ');

/**
 * Returns a git diff --stat summary of staged files, preceded by a note.
 * A summary above MAX_DIFF_CHARS is cut on a whole line, and keeps git's total line last.
 * @param {string[]} excludedFiles - Files to exclude from the summary
 * @returns {Promise<string>} Note followed by the stat summary
 */
export async function getDiffStat(excludedFiles) {
  const repo = __.getRepo();
  const excludes = _.map(excludedFiles, (file) => `:(exclude)${file}`);
  const stat = await repo.run([
    'diff',
    '--cached',
    '--stat=200',
    '-M',
    '--',
    '.',
    ...excludes,
  ]);

  return `${NOTE}\n\n${__.truncateStat(stat)}`;
}

__ = {
  /**
   * Cuts the file lines of a stat summary to MAX_DIFF_CHARS, on a whole line.
   * The last line is git's total line, and always stays last.
   * @param {string} stat - Output of git diff --stat
   * @returns {string} The stat summary, truncated if too long
   */
  truncateStat(stat) {
    const lines = _.chain(stat).trimEnd().split('\n').value();
    const fileText = _.chain(lines).initial().join('\n').value();
    if (fileText.length <= MAX_DIFF_CHARS) {
      return stat;
    }

    // Keep one extra char so a newline at the limit still ends a whole line
    const cut = fileText.slice(0, MAX_DIFF_CHARS + 1);
    const kept = cut.slice(0, cut.lastIndexOf('\n'));
    return `${kept}\n${_.last(lines)}`;
  },
  getRepo,
};
