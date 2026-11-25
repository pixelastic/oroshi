import path from 'node:path';
import { _, pMap } from 'golgoth';
import { resolveScope, __ as scopeHelpers } from './resolveScope.js';

export let __;

/**
 * List the Worktrees of a project, each with its session count
 * @param {string} mainPath - Absolute path of the Git Repo Main
 * @param {object} [options] - Options, passed to resolveScope
 * @returns {Promise<object[]>} Worktrees, as { path, name, sessionCount }, the
 * Git Repo Main first. A Worktree without session has a count of zero
 */
export async function listWorktrees(mainPath, options = {}) {
  const worktreePaths = [mainPath, ...(await __.linkedPaths(mainPath))];

  return await pMap(worktreePaths, async (worktreePath) => ({
    path: worktreePath,
    name: path.basename(worktreePath),
    sessionCount: await __.countSessions(worktreePath, options),
  }));
}

__ = {
  /**
   * List the existing Worktrees of a Git Repo Main
   * @param {string} mainPath - Absolute path of the Git Repo Main
   * @returns {Promise<string[]>} Absolute paths, without the Git Repo Main
   */
  linkedPaths(mainPath) {
    return scopeHelpers.linkedWorktrees(mainPath);
  },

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
   * Count the sessions of a Worktree, sub-agent files excluded
   * @param {string} worktreePath - Path of the Worktree
   * @param {object} options - Options, passed to resolveScope
   * @returns {Promise<number>} Number of sessions, zero when it has none
   */
  async countSessions(worktreePath, options) {
    try {
      const files = await __.resolveFiles(worktreePath, options);
      return _.reject(files, (file) => _.includes(file, '/subagents/')).length;
    } catch {
      return 0;
    }
  },
};
