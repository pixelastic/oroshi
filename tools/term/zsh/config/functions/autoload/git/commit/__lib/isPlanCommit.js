import { _ } from 'golgoth';
import { absolute } from 'firost';

/**
 * Check if a commit creates a plan.
 * Plans are saved in OROSHI_FOLDER_PLANS, and PRD.md is never modified after the
 * first commit, so staging it there means the plan is being created.
 * @param {string} repoPath - Path of the repo being committed
 * @param {Array<{name: string}>} stagedFiles - Staged files of the repo
 * @returns {boolean} True when the commit creates a plan
 */
export function isPlanCommit(repoPath, stagedFiles) {
  const plansDirectory = process.env.OROSHI_FOLDER_PLANS;
  if (!plansDirectory) {
    return false;
  }

  const isInPlansDirectory = _.startsWith(
    absolute(repoPath),
    `${absolute(plansDirectory)}/`,
  );
  return isInPlansDirectory && _.some(stagedFiles, { name: 'PRD.md' });
}
