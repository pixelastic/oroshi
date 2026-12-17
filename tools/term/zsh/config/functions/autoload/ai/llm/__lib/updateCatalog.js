import { fileURLToPath } from 'node:url';
import { _ } from 'golgoth';
import { read, write } from 'firost';
import { applyEdits, modify } from 'jsonc-parser';
import { computeHidden } from './computeHidden.js';
import { loadModels } from './loadModels.js';

export let __;

const DEFAULT_CATALOG_PATH = fileURLToPath(
  new URL('../__data/models.jsonc', import.meta.url),
);
// Edits go through jsonc-parser to keep the comments of the Catalog
const FORMAT = { formattingOptions: { insertSpaces: true, tabSize: 2 } };

/**
 * Write the measures of a Model in the Catalog, then recompute hidden for every Model
 * @param {object} options - Options
 * @param {string} options.providerName - Provider of the Model
 * @param {string} options.model - Model, as named in the Catalog
 * @param {object} options.measures - Quality, speed and cost, as computed by computeBenchmarkStats
 * @param {string} [options.filepath] - Path of the Catalog file
 * @returns {Promise<void>}
 */
export async function updateCatalog({
  providerName,
  model,
  measures,
  filepath = DEFAULT_CATALOG_PATH,
}) {
  const models = await loadModels(filepath);
  if (!_.some(models, { providerName, model })) {
    throw new Error(
      `Unknown model ${providerName}/${model}, it is not in the Catalog`,
    );
  }

  const content = await read(filepath);
  const edits = [
    { path: [providerName, model, 'price', 'prompt'], value: measures.cost },
    { path: [providerName, model, 'speed', 'prompt'], value: measures.speed },
    {
      path: [providerName, model, 'quality', 'prompt'],
      value: measures.quality,
    },
  ];
  await write(__.applyAll(content, edits), filepath);

  const hiddenEdits = _.map(
    computeHidden(await loadModels(filepath)),
    (entry) => ({
      path: [entry.providerName, entry.model, 'hidden'],
      value: entry.hidden,
    }),
  );
  await write(__.applyAll(await read(filepath), hiddenEdits), filepath);
}

__ = {
  /**
   * Apply a list of value edits to a JSONC text, one after the other
   * @param {string} content - JSONC text
   * @param {object[]} edits - Path and value of each edit
   * @returns {string} The edited text
   */
  applyAll(content, edits) {
    return _.reduce(
      edits,
      (text, { path, value }) =>
        applyEdits(text, modify(text, path, value, FORMAT)),
      content,
    );
  },
};
