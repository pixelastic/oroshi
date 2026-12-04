import { _ } from 'golgoth';
import { absolute, dirname, read, remove, tmpDirectory, write } from 'firost';
import { askModel } from './askModel.js';
import { commitWithHint } from './commitWithHint.js';
import { commitWithoutHint } from './commitWithoutHint.js';
import { getRepo, init } from './config.js';
import { formatMessage } from './format.js';
import { getCommitHint } from './getCommitHint.js';
import { isPlanCommit } from './isPlanCommit.js';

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

  // Plans are committed in their own repo, the first commit must be typed plan
  const isPlan = __.isPlanCommit(repoPath ?? process.cwd(), stagedFiles);
  const planPrompt = isPlan ? await __.getPlanPrompt() : null;

  const input = _.chain([prompt, planPrompt, diff])
    .compact()
    .join('\n\n')
    .value();
  // A failure of the Model throws, which blocks the commit
  const output = await __.askModelWithTextFile(input);
  const commitMessage = __.formatMessage(output);
  console.log(commitMessage);
}

__ = {
  /**
   * Ask the Model, with the text written to a temporary file.
   * The file is removed whether the Model succeeds or fails.
   * @param {string} text - Instruction followed by the diff
   * @returns {Promise<string>} Raw output of the Model
   */
  async askModelWithTextFile(text) {
    const directory = tmpDirectory('git-commit-message');
    const textFile = `${directory}/prompt.md`;
    await write(text, textFile);

    try {
      return await __.askModel(textFile);
    } finally {
      await remove(directory);
    }
  },
  /**
   * @returns {Promise<string>} Instruction for the commit that creates a plan
   */
  async getPlanPrompt() {
    return await read(absolute(dirname(), '../__prompts/prompt-plan.md'));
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
  askModel,
  formatMessage,
  isPlanCommit,
};
