import { saveRuns } from './benchmarkRuns.js';
import { computeBenchmarkFingerprint } from './computeBenchmarkFingerprint.js';
import { computeBenchmarkStats } from './computeBenchmarkStats.js';
import { findCatalogModel } from './findCatalogModel.js';
import { loadProblems } from './loadProblems.js';
import { parseModelPath } from './parseModelPath.js';
import { runBenchmark } from './runBenchmark.js';
import { updateCatalog } from './updateCatalog.js';

export let __;

/**
 * Benchmark a Model of the Catalog, save the detail of its calls in its run file, and write its measures and the fingerprint of the benchmark in the Catalog
 * @param {object} options - Options
 * @param {string} options.path - Full path of the Model, like together/openai/gpt-oss-120b
 * @param {string} [options.catalogPath] - Path of the Catalog file, defaults to the real one
 * @param {number} options.attempts - Number of calls per problem
 * @param {number} options.timeoutMs - Time after which a call counts as failed
 * @param {Function} options.onProgress - Called with the progress, as by runBenchmark
 * @returns {Promise<{quality: number, reliability: number, speed: number|null, cost: number|null}>} The measures written in the Catalog, with the duration and the cost of one pass of the suite
 */
export async function benchmarkModel({
  path,
  catalogPath,
  attempts,
  timeoutMs,
  onProgress,
}) {
  const { providerName, model } = parseModelPath(path);
  const entry = await __.findCatalogModel({ path, catalogPath });

  const problems = await __.loadProblems();
  const runs = await __.runBenchmark({
    path,
    problems,
    attempts,
    timeoutMs,
    onProgress,
  });
  const measures = __.computeBenchmarkStats(runs, entry.price);
  const fingerprint = await __.computeBenchmarkFingerprint({ attempts });
  await __.saveRuns({
    providerName,
    model,
    runs,
    price: entry.price,
    fingerprint,
    catalogPath,
  });
  await __.updateCatalog({
    providerName,
    model,
    measures,
    fingerprint,
    filepath: catalogPath,
  });
  return measures;
}

__ = {
  findCatalogModel,
  loadProblems,
  runBenchmark,
  computeBenchmarkStats,
  computeBenchmarkFingerprint,
  saveRuns,
  updateCatalog,
};
