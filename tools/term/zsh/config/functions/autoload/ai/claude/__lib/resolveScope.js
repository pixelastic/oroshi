import os from 'node:os';
import path from 'node:path';
import { _ } from 'golgoth';
import { glob, run } from 'firost';

export let __;

/**
 * List the session files of a scope, sub-agent files included
 * @param {string} scope - Kind of scope: "session" or "worktree"
 * @param {string} id - Session uuid, or path of a Worktree. The Git Repo Main
 * counts as a Worktree, and so does its plan directory
 * @param {object} [options] - Options
 * @param {string} [options.projectsDirectory] - Folder holding the project
 * folders. Defaults to $CLAUDE_PROJECTS_DIR, then ~/.claude/projects
 * @returns {string[]} Absolute file paths
 * @throws {Error} When the scope is unknown, the path is not a Worktree, or
 * no session file matches
 */
export async function resolveScope(scope, id, options = {}) {
  const projectsDirectory =
    options.projectsDirectory ||
    process.env.CLAUDE_PROJECTS_DIR ||
    path.join(os.homedir(), '.claude', 'projects');

  if (scope === 'session') {
    return await __.resolveSession(id, projectsDirectory);
  }
  if (scope === 'worktree') {
    return await __.resolveWorktree(id, projectsDirectory);
  }
  throw new Error(`Unknown scope: ${scope}`);
}

__ = {
  /**
   * List the file of a session and its sub-agent files
   * @param {string} sessionId - Session uuid
   * @param {string} projectsDirectory - Folder holding the project folders
   * @returns {Promise<string[]>} Absolute file paths
   */
  async resolveSession(sessionId, projectsDirectory) {
    // Reject ids that would act as a glob pattern
    const files = /^[\w-]+$/.test(sessionId)
      ? await glob([
          `${projectsDirectory}/*/${sessionId}.jsonl`,
          `${projectsDirectory}/*/${sessionId}/subagents/*.jsonl`,
        ])
      : [];
    if (_.isEmpty(files)) {
      throw new Error(`Unknown session: ${sessionId}`);
    }
    return files;
  },

  /**
   * List the session files of a Worktree and of its plan directory
   * @param {string} worktreePath - Path of the Worktree
   * @param {string} projectsDirectory - Folder holding the project folders
   * @returns {Promise<string[]>} Absolute file paths
   */
  async resolveWorktree(worktreePath, projectsDirectory) {
    const directory = path.resolve(worktreePath);
    if (!(await __.isWorktree(directory))) {
      throw new Error(`Not a worktree: ${worktreePath}`);
    }

    const planDirectory = await __.planDirectory(directory);
    const patterns = _.flatMap(
      [directory, planDirectory],
      (workingDirectory) => {
        const folder = `${projectsDirectory}/${__.folderName(workingDirectory)}`;
        return [`${folder}/*.jsonl`, `${folder}/*/subagents/*.jsonl`];
      },
    );

    const files = await glob(patterns);
    if (_.isEmpty(files)) {
      throw new Error(`No sessions found for: ${worktreePath}`);
    }
    return files;
  },

  /**
   * Name the project folder Claude Code uses for a working directory
   * Every character that is not a letter or a digit becomes a dash
   * @param {string} directory - Absolute path of the working directory
   * @returns {string} Folder name
   */
  folderName(directory) {
    return directory.replace(/[^a-zA-Z0-9]/g, '-');
  },

  /**
   * Check that a path is a Worktree, or the Git Repo Main
   * @param {string} directory - Absolute path
   * @returns {Promise<boolean>} True when git-worktree-main accepts the path
   */
  async isWorktree(directory) {
    try {
      await __.zsh('git-worktree-main "$@"', directory);
      return true;
    } catch {
      return false;
    }
  },

  /**
   * Find the plan directory of a Worktree
   * @param {string} directory - Absolute path of the Worktree
   * @returns {Promise<string>} Absolute path of the plan directory
   */
  async planDirectory(directory) {
    const { stdout } = await __.zsh('plan-directory "$@"', directory);
    return _.trim(stdout);
  },

  /**
   * Run a zsh function of the helpers, which needs an interactive zsh to exist
   * @param {string} script - Script to run, which reads its arguments as "$@"
   * @param {...string} args - Arguments of the script
   * @returns {Promise<object>} The result of run, with its stdout
   */
  zsh(script, ...args) {
    return run(['zsh', '-ic', script, 'zsh', ...args], {
      stdout: false,
      stderr: false,
    });
  },
};
