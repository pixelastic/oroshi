import { _ } from 'golgoth';
import { runSandboxed } from './runSandboxed.js';

export let __;

// The tests of a problem are fast, this only stops a program that never ends
const SCORE_TIMEOUT_MS = 60000;
const FENCE = /```[^\n]*\n([\s\S]*?)(?:```|$)/;

/**
 * Run the tests of a problem against the answer of a Model
 * @param {object} problem - Problem, as read by loadProblems
 * @param {string} answer - Raw answer of the Model
 * @returns {Promise<{passed: number, total: number}>} Passed and total test counts
 */
export async function scoreAnswer(problem, answer) {
  const failed = { passed: 0, total: problem.testCount };
  const content = __.extractContent(answer);
  if (_.isEmpty(content)) {
    return failed;
  }

  const { stdout, timedOut } = await runSandboxed({
    runtime: problem.runtime,
    files: { ...problem.testFiles, [problem.answerFile]: content },
    timeoutMs: SCORE_TIMEOUT_MS,
  });
  return timedOut ? failed : (__.parseResult(stdout) ?? failed);
}

__ = {
  /**
   * Take the code or JSON out of an answer, without its Markdown code fence
   * @param {string} answer - Raw answer of the Model
   * @returns {string} The content, empty when the answer is blank
   */
  extractContent(answer) {
    const fenced = _.get(FENCE.exec(answer), 1);
    return _.trim(fenced ?? answer);
  },
  /**
   * Read the counts that the tests of a problem print on their last line
   * @param {string} stdout - Output of the tests
   * @returns {{passed: number, total: number}|undefined} The counts, undefined when the last line is no result
   */
  parseResult(stdout) {
    try {
      const { passed, total } = JSON.parse(_.last(_.trim(stdout).split('\n')));
      return _.isFinite(passed) && _.isFinite(total)
        ? { passed, total }
        : undefined;
    } catch {
      return undefined;
    }
  },
};
