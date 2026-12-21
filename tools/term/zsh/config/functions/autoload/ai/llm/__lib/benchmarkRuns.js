import path from 'node:path';
import { _ } from 'golgoth';
import { exists, readJson, writeJson } from 'firost';
import { DEFAULT_CATALOG_PATH } from './catalogPath.js';

export let __;

/**
 * Save the detail of every call of a benchmark run, one file per Model
 * A new run replaces the file of the Model
 * @param {object} options - Options
 * @param {string} options.providerName - Name of the Provider, like together
 * @param {string} options.model - Model identifier, like openai/gpt-oss-120b
 * @param {object[]} options.runs - One per call, as returned by runBenchmark
 * @param {object} [options.price] - Catalog price of the Model at the time of the run, only its perMillionTokens is kept
 * @param {string} [options.fingerprint] - Fingerprint of the benchmark
 * @param {string} [options.catalogPath] - Path of the Catalog file, the run files are in the folder next to it. Defaults to the real one
 * @returns {Promise<void>}
 */
export async function saveRuns({
  providerName,
  model,
  runs,
  price,
  fingerprint,
  catalogPath,
}) {
  const content = {
    date: new Date().toISOString(),
    fingerprint,
    price: { perMillionTokens: price?.perMillionTokens },
    runs: _.map(runs, __.toRecord),
  };
  await writeJson(content, __.runFile({ providerName, model, catalogPath }));
}

/**
 * Read the run file of a Model
 * @param {object} options - Options
 * @param {string} options.providerName - Name of the Provider, like together
 * @param {string} options.model - Model identifier, like openai/gpt-oss-120b
 * @param {string} [options.catalogPath] - Path of the Catalog file, the run files are in the folder next to it. Defaults to the real one
 * @returns {Promise<object|undefined>} The date, fingerprint, price snapshot and records of the last run, undefined when the Model has no run file
 */
export async function loadRuns({ providerName, model, catalogPath }) {
  const filepath = __.runFile({ providerName, model, catalogPath });
  if (!(await exists(filepath))) {
    return undefined;
  }
  return await readJson(filepath);
}

__ = {
  /**
   * Find the run file of a Model
   * @param {object} options - Options
   * @param {string} options.providerName - Name of the Provider
   * @param {string} options.model - Model identifier
   * @param {string} [options.catalogPath] - Path of the Catalog file
   * @returns {string} Path of the file
   */
  runFile({ providerName, model, catalogPath = DEFAULT_CATALOG_PATH }) {
    return path.join(
      path.dirname(catalogPath),
      'benchmark-runs',
      providerName,
      `${model}.json`,
    );
  },
  /**
   * Flatten a run into the record saved in the file
   * @param {object} run - Run, as returned by runBenchmark
   * @param {string} run.problem - Name of the problem
   * @param {number} run.attempt - Number of the attempt
   * @param {number} run.passed - Count of passed tests
   * @param {number} run.total - Count of tests
   * @param {boolean} run.timedOut - Whether the call timed out
   * @param {boolean} run.truncated - Whether the reply was cut off at the token limit
   * @param {object|null} run.stats - Stats of the call, null when there was no reply
   * @returns {object} The record
   */
  toRecord({ problem, attempt, passed, total, timedOut, truncated, stats }) {
    return {
      problem,
      attempt,
      passed,
      total,
      timedOut,
      truncated,
      durationMs: stats?.durationMs ?? null,
      inputTokens: stats?.inputTokens ?? null,
      outputTokens: stats?.outputTokens ?? null,
      hiddenTokens: stats?.hiddenTokens ?? null,
    };
  },
};
