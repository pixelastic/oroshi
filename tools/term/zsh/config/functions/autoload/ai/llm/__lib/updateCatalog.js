import { _ } from 'golgoth';
import { DEFAULT_CATALOG_PATH } from './catalogPath.js';
import { computeHidden } from './computeHidden.js';
import { editCatalog } from './editCatalog.js';
import { loadModels } from './loadModels.js';

/**
 * Write the measures of a Model and the fingerprint of the benchmark in the Catalog, then recompute hidden for the Models measured with this fingerprint
 * @param {object} options - Options
 * @param {string} options.providerName - Provider of the Model
 * @param {string} options.model - Model, as named in the Catalog
 * @param {object} options.measures - Quality, reliability, speed (seconds per pass) and cost (dollars per pass), as computed by computeBenchmarkStats
 * @param {string} options.fingerprint - Fingerprint of the benchmark that made the measures, as computed by computeBenchmarkFingerprint
 * @param {string} [options.currentFingerprint] - Fingerprint of the current benchmark, which selects the Models compared for hidden. Defaults to the fingerprint of the measures
 * @param {string} [options.filepath] - Path of the Catalog file
 * @returns {Promise<void>}
 */
export async function updateCatalog({
  providerName,
  model,
  measures,
  fingerprint,
  currentFingerprint = fingerprint,
  filepath = DEFAULT_CATALOG_PATH,
}) {
  await editCatalog({
    filepath,
    assertModel: { providerName, model },
    edits: [
      { path: [providerName, model, 'price', 'prompt'], value: measures.cost },
      { path: [providerName, model, 'speed', 'prompt'], value: measures.speed },
      {
        path: [providerName, model, 'quality', 'prompt'],
        value: measures.quality,
      },
      {
        path: [providerName, model, 'reliability', 'prompt'],
        value: measures.reliability,
      },
      { path: [providerName, model, 'fingerprint'], value: fingerprint },
    ],
  });

  const models = await loadModels(filepath);
  const hiddenEdits = _.chain(computeHidden(models, currentFingerprint))
    .zip(models)
    .reject(([computed, current]) => computed.hidden === current.hidden)
    .map(([computed]) => ({
      path: [computed.providerName, computed.model, 'hidden'],
      value: computed.hidden,
    }))
    .value();
  if (!_.isEmpty(hiddenEdits)) {
    await editCatalog({ filepath, edits: hiddenEdits });
  }
}
