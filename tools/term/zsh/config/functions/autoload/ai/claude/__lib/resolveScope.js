import path from 'node:path';
import { _, pMap } from 'golgoth';
import { glob, run } from 'firost';
import { projectsDirectory as defaultDirectory } from './sessionFiles.js';

export let __;

/**
 * List the session files of a scope, sub-agent files included
 * @param {string} scope - Kind of scope: "session", "worktree" or "project"
 * @param {string} id - Session uuid, path of a Worktree, or Repo Name. The Git
 * Repo Main counts as a Worktree, and so does its plan directory
 * @param {object} [options] - Options
 * @param {string} [options.projectsDirectory] - Folder holding the project
 * folders. Defaults to $CLAUDE_PROJECTS_DIR, then ~/.claude/projects
 * @returns {string[]} Absolute file paths
 * @throws {Error} When the scope is unknown, the path is not a Worktree, the
 * project is unknown, or no session file matches
 */
export async function resolveScope(scope, id, options = {}) {
  const directory = defaultDirectory(options);

  if (scope === 'session') {
    return await __.resolveSession(id, directory);
  }
  if (scope === 'worktree') {
    return await __.resolveWorktree(id, directory);
  }
  if (scope === 'project') {
    return await __.resolveProject(id, directory);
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
    const patterns = _.flatMap([directory, planDirectory], (workingDirectory) =>
      __.sessionPatterns(
        `${projectsDirectory}/${__.folderName(workingDirectory)}`,
      ),
    );

    const files = await glob(patterns);
    if (_.isEmpty(files)) {
      throw new Error(`No sessions found for: ${worktreePath}`);
    }
    return files;
  },

  /**
   * List the session files of a project: its Git Repo Main, its existing
   * Worktrees, and their plan directories. Deleted Worktrees are found through
   * the `<repo>--` prefix of their Worktree Directory Name
   * @param {string} name - Repo Name of the project
   * @param {string} projectsDirectory - Folder holding the project folders
   * @returns {Promise<string[]>} Absolute file paths
   */
  async resolveProject(name, projectsDirectory) {
    // Reject names that would act as a glob pattern
    const mainPath = /^[\w.-]+$/.test(name) ? await __.projectMain(name) : null;
    const worktrees = mainPath
      ? [mainPath, ...(await __.linkedWorktrees(mainPath))]
      : [];
    const planDirectories = await pMap(worktrees, (worktree) =>
      __.planDirectory(worktree),
    );

    // Folders of deleted Worktrees and plan directories only share a prefix
    const stores = _.compact([
      process.env.OROSHI_FOLDER_WORKTREES,
      mainPath && path.dirname(planDirectories[0]),
    ]);
    const folders = _.map(
      [...worktrees, ...planDirectories],
      (directory) => `${projectsDirectory}/${__.folderName(directory)}`,
    );
    const prefixes = _.map(
      stores,
      (store) =>
        `${projectsDirectory}/${__.folderName(path.join(store, `${name}--`))}*`,
    );

    const files = _.uniq(
      await glob(_.flatMap([...folders, ...prefixes], __.sessionPatterns)),
    );
    if (_.isEmpty(files)) {
      throw new Error(`Unknown project: ${name}`);
    }
    return files;
  },

  /**
   * Build the glob patterns of the session files of a project folder
   * @param {string} folder - Absolute path of the project folder, or a glob
   * pattern matching several
   * @returns {string[]} Glob patterns for sessions and sub-agent sessions
   */
  sessionPatterns(folder) {
    return [`${folder}/*.jsonl`, `${folder}/*/subagents/*.jsonl`];
  },

  /**
   * Find the Git Repo Main of a project
   * @param {string} name - Repo Name of the project
   * @returns {Promise<string|null>} Absolute path, or null for an unknown
   * project
   */
  async projectMain(name) {
    try {
      const { stdout } = await __.zsh(
        'local projectPath="$(project-path "$1")" && [[ "$projectPath" != "" ]] && git-worktree-main "$projectPath"',
        name,
      );
      return _.trim(stdout) || null;
    } catch {
      return null;
    }
  },

  /**
   * List the existing Worktrees of a Git Repo Main
   * @param {string} mainPath - Absolute path of the Git Repo Main
   * @returns {Promise<string[]>} Absolute paths, without the Git Repo Main
   */
  async linkedWorktrees(mainPath) {
    const { stdout } = await __.zsh(
      'cd "$1" && git-worktree-list-raw',
      mainPath,
    );
    // Each line reads: branch▮path▮dirtyCount▮ahead▮behind▮date▮message
    return _.chain(stdout)
      .split('\n')
      .compact()
      .map((line) => line.split('▮')[1])
      .value();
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
   * Run a zsh function of the helpers, which needs an interactive zsh to exist. setsid detaches the terminal, so the interactive zsh does not steal it from fzf
   * @param {string} script - Script to run, which reads its arguments as "$@"
   * @param {...string} args - Arguments of the script
   * @returns {Promise<object>} The result of run, with its stdout
   */
  zsh(script, ...args) {
    return run(['setsid', '-w', 'zsh', '-ic', script, 'zsh', ...args], {
      stdout: false,
      stderr: false,
    });
  },
};
