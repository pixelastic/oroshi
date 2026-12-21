import { _, pMap } from 'golgoth';
import { promptWithRetries } from './promptWithRetries.js';
import { scoreAnswer } from './scoreAnswer.js';

export let __;

// The error of the adapter when the Model spends all its tokens before it answers
const TOKEN_LIMIT_PATTERN = /finish_reason: length/;
const CUT_OFF_CALL = {
  answer: '',
  stats: null,
  timedOut: false,
  truncated: true,
};

/**
 * Call a Model on every problem, then score the answers
 * Calls run strictly one after the other, and nothing else runs between two of
 * them, so the timings stay comparable. The scoring waits for the last call
 * @param {object} options - Options
 * @param {string} options.path - Full path of the Model, like groq/openai/gpt-oss-120b
 * @param {object[]} options.problems - Problems, as read by loadProblems
 * @param {number} options.attempts - Number of calls per problem
 * @param {number} options.timeoutMs - Time after which a call counts as failed
 * @param {Function} options.onProgress - Called with the progress, before each call and before the scoring
 * @returns {Promise<object[]>} One run per call: problem, attempt, passed, total, timedOut and stats (with durationMs)
 * A reply cut off at the token limit stops the calls, and every run left is flagged truncated
 */
export async function runBenchmark({
  path,
  problems,
  attempts,
  timeoutMs,
  onProgress,
}) {
  const start = performance.now();
  const queue = _.flatMap(problems, (problem, problemIndex) =>
    _.chain(1)
      .range(attempts + 1)
      .map((attempt) => ({
        problem,
        problemNumber: problemIndex + 1,
        attempt,
      }))
      .value(),
  );
  let cost = 0;
  let cutOff = false;

  // One at a time, so the calls never compete for the machine or the network
  const calls = await pMap(
    queue,
    async ({ problem, problemNumber, attempt }, index) => {
      onProgress({
        phase: 'call',
        step: index + 1,
        steps: queue.length,
        problem: problem.name,
        problemNumber,
        attempt,
        elapsedMs: performance.now() - start,
        cost,
      });
      // A reply cut off at the token limit is a hard fail, no need to call again
      if (cutOff) {
        return { problem, attempt, ...CUT_OFF_CALL };
      }
      let call;
      try {
        call = await __.promptWithRetries({
          path,
          prompt: problem.statement,
          timeoutMs,
        });
      } catch (error) {
        if (!TOKEN_LIMIT_PATTERN.test(error.message)) {
          throw error;
        }
        cutOff = true;
        return { problem, attempt, ...CUT_OFF_CALL };
      }
      cost += call.stats?.cost ?? 0;
      return { problem, attempt, ...call, truncated: false };
    },
    { concurrency: 1 },
  );

  onProgress({
    phase: 'score',
    steps: queue.length,
    elapsedMs: performance.now() - start,
    cost,
  });
  return Promise.all(
    _.map(
      calls,
      async ({ problem, attempt, answer, stats, timedOut, truncated }) => {
        const { passed, total } = await __.scoreAnswer(problem, answer);
        return {
          problem: problem.name,
          attempt,
          passed,
          total,
          timedOut,
          truncated,
          stats,
        };
      },
    ),
  );
}

__ = {
  promptWithRetries,
  scoreAnswer,
};
