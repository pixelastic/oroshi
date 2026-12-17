import { _ } from 'golgoth';
import { computeBenchmarkStats } from './computeBenchmarkStats.js';
import { loadModels } from './loadModels.js';
import { loadProblems } from './loadProblems.js';
import { runBenchmark } from './runBenchmark.js';
import { updateCatalog } from './updateCatalog.js';

export let __;

/**
 * Benchmark a Model of the Catalog, and write its measures in the Catalog
 * @param {object} options - Options
 * @param {string} options.path - Full path of the Model, like together/openai/gpt-oss-120b
 * @param {string} [options.catalogPath] - Path of the Catalog file, defaults to the real one
 * @param {number} options.attempts - Number of calls per problem
 * @param {number} options.timeoutMs - Time after which a call counts as failed
 * @param {Function} options.onProgress - Called with the progress, as by runBenchmark
 * @returns {Promise<{quality: number, speed: number|null, cost: number|null}>} The measures written in the Catalog
 */
export async function benchmarkModel({
  path,
  catalogPath,
  attempts,
  timeoutMs,
  onProgress,
}) {
  // Model names can contain slashes, only the first one splits
  const [providerName, ...rest] = path.split('/');
  const model = rest.join('/');
  const entry = _.find(await __.loadModels(catalogPath), {
    providerName,
    model,
  });
  if (!entry) {
    throw new Error(
      `Unknown model ${path}, it is not in the Catalog. List the Models with llm-model-list --all`,
    );
  }

  const problems = await __.loadProblems();
  const runs = await __.runBenchmark({
    path,
    problems,
    attempts,
    timeoutMs,
    onProgress,
  });
  const measures = __.computeBenchmarkStats(runs, entry.price);
  await __.updateCatalog({
    providerName,
    model,
    measures,
    filepath: catalogPath,
  });
  return measures;
}

__ = {
  loadModels,
  loadProblems,
  runBenchmark,
  computeBenchmarkStats,
  updateCatalog,
};
