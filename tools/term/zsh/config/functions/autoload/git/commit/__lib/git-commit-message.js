import { _ } from 'golgoth';
import { remove, tmpDirectory, write } from 'firost';
import { commitWithHint } from './commitWithHint.js';
import { commitWithoutHint } from './commitWithoutHint.js';
import { getRepo, init } from './config.js';
import { formatMessage } from './format.js';
import { generateWithShadows } from './generateWithShadows.js';
import { getCommitHint } from './getCommitHint.js';
import { saveShadowRecord } from './saveShadowRecord.js';

export let __;

export const IGNORED_FILES = ['yarn.lock'];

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

  const input = `${prompt}\n\n${diff}`;
  const results = await __.generateWithTextFile(input);
  await __.saveShadowRecord({ input, results, repoRoot: repo.root });

  // Sonnet is the only source of the printed message. When it failed, the
  // record is already written: block the commit without printing anything
  const sonnet = _.find(results, { name: 'sonnet' });
  if (sonnet.error) {
    throw sonnet.error;
  }
  const commitMessage = __.formatMessage(sonnet.output);
  console.log(commitMessage);
}

__ = {
  /**
   * Ask every Model, with the text written to a temporary file.
   * The file is removed whether the Models succeed or fail.
   * @param {string} text - Instruction followed by the diff
   * @returns {Promise<object[]>} Result of each Model
   */
  async generateWithTextFile(text) {
    const directory = tmpDirectory('git-commit-message');
    const textFile = `${directory}/prompt.md`;
    await write(text, textFile);

    try {
      return await __.generateWithShadows(textFile);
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
  generateWithShadows,
  saveShadowRecord,
  formatMessage,
};
