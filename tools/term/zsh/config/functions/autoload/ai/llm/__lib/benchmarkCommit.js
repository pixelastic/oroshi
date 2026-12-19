import { _, pMap } from 'golgoth';
import { askCandidate } from './askCandidate.js';
import { computeCommitScore } from './computeCommitScore.js';
import { judgePair } from './judgePair.js';
import { loadCommitFixtures } from './loadCommitFixtures.js';
import { loadModels } from './loadModels.js';
import { updateCommitQuality } from './updateCommitQuality.js';

export let __;

// Fixtures in flight at the same time. The bench stores no speed and no cost
// of the candidate, so parallel calls do not skew it
const CONCURRENCY = 4;
const COUNTER_OF_VERDICT = { win: 'wins', tie: 'ties', loss: 'losses' };

/**
 * Score a Model of the Catalog on its commit messages, and write the score in the Catalog
 * Each fixture gets one candidate message, judged against the reference
 * @param {object} options - Options
 * @param {string} options.path - Full path of the Model, like together/openai/gpt-oss-120b
 * @param {string} [options.catalogPath] - Path of the Catalog file, defaults to the real one
 * @param {number} options.timeoutMs - Time after which a candidate call counts as failed
 * @param {Function} options.onProgress - Called after each fixture with done, total, wins, ties, losses and cost
 * @returns {Promise<{wins: number, ties: number, losses: number, score: number, cost: number}>} The counts, the score written in the Catalog, and the total cost of the judge in dollars
 */
export async function benchmarkCommit({
  path,
  catalogPath,
  timeoutMs,
  onProgress,
}) {
  // Model names can contain slashes, only the first one splits
  const [providerName, ...rest] = path.split('/');
  const model = rest.join('/');
  const models = await __.loadModels(catalogPath);
  if (!_.some(models, { providerName, model })) {
    throw new Error(
      `Unknown model ${path}, it is not in the Catalog. List the Models with llm-model-list --all`,
    );
  }

  const fixtures = await __.loadCommitFixtures();
  const tally = { done: 0, wins: 0, ties: 0, losses: 0, cost: 0 };
  const verdicts = await pMap(
    fixtures,
    async (fixture) => {
      const result = await __.benchmarkFixture({ path, fixture, timeoutMs });
      __.record(tally, result);
      onProgress({ ...tally, total: fixtures.length });
      return result.verdict;
    },
    { concurrency: CONCURRENCY },
  );

  const result = computeCommitScore(verdicts);
  await __.updateCommitQuality({
    providerName,
    model,
    score: result.score,
    filepath: catalogPath,
  });
  return { ...result, cost: tally.cost };
}

__ = {
  /**
   * Get the message of the Model for one fixture, and judge it
   * @param {object} options - Options
   * @param {string} options.path - Full path of the Model
   * @param {object} options.fixture - A commit fixture
   * @param {number} options.timeoutMs - Time after which the candidate call counts as failed
   * @returns {Promise<{verdict: string, cost: number}>} A failed candidate call is a loss at cost 0, as the judge never sees it
   */
  async benchmarkFixture({ path, fixture, timeoutMs }) {
    const candidate = await __.askCandidate({
      path,
      input: fixture.input,
      timeoutMs,
    });
    if (candidate === null) {
      return { verdict: 'loss', cost: 0 };
    }
    return await __.judgePair({
      diff: fixture.input,
      reference: fixture.reference,
      candidate,
    });
  },
  /**
   * Add the result of one fixture to the running counts
   * @param {object} tally - Running counts, changed in place
   * @param {object} result - Verdict and cost of the fixture
   * @param {string} result.verdict - win, tie or loss
   * @param {number} result.cost - Cost of the judge in dollars
   * @returns {void}
   */
  record(tally, { verdict, cost }) {
    tally.done += 1;
    tally.cost += cost;
    tally[COUNTER_OF_VERDICT[verdict]] += 1;
  },
  loadModels,
  loadCommitFixtures,
  askCandidate,
  judgePair,
  updateCommitQuality,
};
