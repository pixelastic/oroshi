import { readdir } from 'node:fs/promises';
import path from 'node:path';
import { _, pMap } from 'golgoth';
import { resolveScope, __ as scopeHelpers } from './resolveScope.js';
import {
  countSessions as countSessionFiles,
  projectsDirectory,
} from './sessionFiles.js';

export let __;

const CONCURRENCY = 8;

/**
 * List the projects that have sessions, each with its session count
 * @param {object[]} projects - Registered projects, as { name, path }
 * @param {object} [options] - Options, passed to resolveScope
 * @returns {Promise<object[]>} Projects, as { name, path, sessionCount },
 * sorted by name. Projects without session are left out
 */
export async function listProjects(projects, options = {}) {
  const folders = await __.folderNames(options);
  // Resolving a project is slow: only try the ones with a matching folder
  const candidates = _.filter(projects, ({ name, path: projectPath }) =>
    __.hasFolder(folders, name, projectPath),
  );

  const counted = await pMap(
    candidates,
    async ({ name, path: projectPath }) => ({
      name,
      path: projectPath,
      sessionCount: await __.countSessions(name, options),
    }),
    { concurrency: CONCURRENCY },
  );
  return _.chain(counted).reject({ sessionCount: 0 }).sortBy('name').value();
}

__ = {
  /**
   * List the folders holding the sessions
   * @param {object} options - Options, passed to resolveScope
   * @returns {Promise<string[]>} Folder names
   */
  async folderNames(options) {
    try {
      return await readdir(projectsDirectory(options));
    } catch {
      return [];
    }
  },

  /**
   * Check if a folder could hold sessions of a project: the folder of its Git
   * Repo Main and its Worktrees, or of its Worktrees in the Worktrees store
   * @param {string[]} folders - Folder names
   * @param {string} name - Repo Name of the project
   * @param {string} projectPath - Path of the project
   * @returns {boolean} True when at least one folder matches
   */
  hasFolder(folders, name, projectPath) {
    if (!projectPath) {
      return false;
    }
    const prefixes = _.chain([
      projectPath,
      process.env.OROSHI_FOLDER_WORKTREES &&
        path.join(process.env.OROSHI_FOLDER_WORKTREES, `${name}--`),
    ])
      .compact()
      .map(scopeHelpers.folderName)
      .value();
    return _.some(folders, (folder) =>
      _.some(prefixes, (prefix) => folder.startsWith(prefix)),
    );
  },

  /**
   * List the session files of a project
   * @param {string} name - Repo Name of the project
   * @param {object} options - Options, passed to resolveScope
   * @returns {Promise<string[]>} Absolute file paths
   */
  resolveFiles(name, options) {
    return resolveScope('project', name, options);
  },

  /**
   * Count the sessions of a project, sub-agent files excluded
   * @param {string} name - Repo Name of the project
   * @param {object} options - Options, passed to resolveScope
   * @returns {Promise<number>} Number of sessions, zero when it has none
   */
  async countSessions(name, options) {
    return await countSessionFiles(() => __.resolveFiles(name, options));
  },
};
