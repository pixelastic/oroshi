import { _ } from 'golgoth';
import { ATTEMPTS } from './attempts.js';
import { loadRuns } from './benchmarkRuns.js';
import { computeBenchmarkFingerprint } from './computeBenchmarkFingerprint.js';
import { computeBenchmarkStats } from './computeBenchmarkStats.js';
import { findCatalogModel } from './findCatalogModel.js';
import { parseModelPath } from './parseModelPath.js';
import { updateCatalog } from './updateCatalog.js';

export let __;

/**
 * Derive the measures of a Model again from its saved run file, and write them in the Catalog. No call to any Model
 * @param {object} options - Options
 * @param {string} options.path - Full path of the Model, like together/openai/gpt-oss-120b
 * @param {string} [options.catalogPath] - Path of the Catalog file, defaults to the real one
 * @returns {Promise<{quality: number, reliability: number, speed: number|null, cost: number|null}>} The measures written in the Catalog, computed with the price of the Catalog
 */
export async function recomputeModel({ path, catalogPath }) {
  const { providerName, model } = parseModelPath(path);
  const entry = await __.findCatalogModel({ path, catalogPath });

  const saved = await __.loadRuns({ providerName, model, catalogPath });
  if (!saved) {
    throw new Error(
      `${path} has no run file, benchmark it with llm-model-benchmark ${path}`,
    );
  }

  const runs = _.map(saved.runs, __.toRun);
  const measures = __.computeBenchmarkStats(runs, entry.price);
  await __.updateCatalog({
    providerName,
    model,
    measures,
    fingerprint: saved.fingerprint,
    currentFingerprint: await __.computeBenchmarkFingerprint({
      attempts: ATTEMPTS,
    }),
    filepath: catalogPath,
  });
  return measures;
}

__ = {
  /**
   * Rebuild a run, as runBenchmark returns it, from the record saved in the run file
   * @param {object} record - Record of the run file
   * @param {number|null} record.durationMs - Duration of the call
   * @param {number|null} record.inputTokens - Tokens sent
   * @param {number|null} record.outputTokens - Tokens received
   * @param {number|null} record.hiddenTokens - Reasoning tokens
   * @returns {object} The run, with its stats or null when the call had no reply
   */
  toRun(record) {
    const { durationMs, inputTokens, outputTokens, hiddenTokens, ...run } =
      record;
    const hasStats = durationMs !== null || inputTokens !== null;
    return {
      ...run,
      stats: hasStats
        ? { durationMs, inputTokens, outputTokens, hiddenTokens }
        : null,
    };
  },
  findCatalogModel,
  loadRuns,
  computeBenchmarkFingerprint,
  computeBenchmarkStats,
  updateCatalog,
};
