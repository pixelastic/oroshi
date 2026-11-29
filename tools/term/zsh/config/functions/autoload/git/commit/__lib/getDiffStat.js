import { _ } from 'golgoth';
import { getRepo } from './config.js';

export let __;

const NOTE = [
  'The diff is too large to include in full.',
  'The `git diff --stat` summary follows.',
  'Infer the change from the file paths and line counts.',
].join(' ');

/**
 * Returns a git diff --stat summary of staged files, preceded by a note.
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

  return `${NOTE}\n\n${stat}`;
}

__ = {
  getRepo,
};
