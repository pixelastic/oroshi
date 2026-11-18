import { _ } from 'golgoth';
import { remove, run, tmpDirectory, write } from 'firost';
import { commitWithHint } from './commitWithHint.js';
import { commitWithoutHint } from './commitWithoutHint.js';
import { getRepo, init } from './config.js';
import { formatMessage } from './format.js';
import { getCommitHint } from './getCommitHint.js';

export let __;

export const IGNORED_FILES = ['yarn.lock'];

// Changing the Model is a one-line edit of this constant
export const COMMAND = [
  'bin-zsh',
  'enablers-model-prompt',
  '--modelId',
  'anthropic/claude-sonnet-5-5',
];

/**
 * Generate a commit message from staged files.
 * Short-circuits with a hardcoded message when only ignored files are staged.
 * @param {string} [repoPath] - Optional repo root path
 */
export async function main(repoPath) {
  __.init(repoPath);

  const repo = __.getRepo();
  const stagedFiles = await repo.stagedFilesWithStatus();

  // Nothing staged — the commit hook called us with no work to do
  if (_.isEmpty(stagedFiles)) {
    process.exit(1);
  }

  // Only yarn.lock staged — skip the API, use a hardcoded message
  const onlyYarnLock =
    stagedFiles.length === 1 && stagedFiles[0].name === 'yarn.lock';
  if (onlyYarnLock) {
    console.log('chore(deps): update yarn.lock');
    return;
  }

  // Different prompt/diff if we have a COMMIT_HINT.md (from ralph) or not
  const strategy = await __.getStrategy();

  const prompt = await strategy.getPrompt();
  const diff = await strategy.getDiff();

  if (!diff.trim()) {
    process.exit(1);
  }

  const result = await __.runWithTextFile(`${prompt}\n\n${diff}`);

  const commitMessage = __.formatMessage(result.stdout);
  console.log(commitMessage);
}

__ = {
  /**
   * Run the command with the text written to a temporary file.
   * The file is removed whether the command succeeds or fails.
   * @param {string} text - Instruction followed by the diff
   * @returns {Promise<object>} Result of the command
   */
  async runWithTextFile(text) {
    const directory = tmpDirectory('git-commit-message');
    const textFile = `${directory}/prompt.md`;
    await write(text, textFile);

    try {
      return await __.run([...COMMAND, '--text-file', textFile], {
        stdout: false,
      });
    } finally {
      await remove(directory);
    }
  },
  /**
   * @returns {Promise<object>} Commit strategy (with or without hint)
   */
  async getStrategy() {
    const commitHint = await getCommitHint();
    return commitHint ? commitWithHint : commitWithoutHint;
  },
  init,
  getRepo,
  run,
  formatMessage,
};
