import { fileURLToPath } from 'node:url';
import { _ } from 'golgoth';
import { read, write } from 'firost';
import { applyEdits, modify } from 'jsonc-parser';
import { loadModels } from './loadModels.js';

const DEFAULT_CATALOG_PATH = fileURLToPath(
  new URL('../__data/models.jsonc', import.meta.url),
);
// Edits go through jsonc-parser to keep the comments of the Catalog
const FORMAT = { formattingOptions: { insertSpaces: true, tabSize: 2 } };

/**
 * Write the commit quality of a Model in the Catalog
 * Nothing else changes: the quality of a commit message plays no part in hidden
 * @param {object} options - Options
 * @param {string} options.providerName - Provider of the Model
 * @param {string} options.model - Model, as named in the Catalog
 * @param {number} options.score - Commit score, from -1 to 1
 * @param {string} [options.filepath] - Path of the Catalog file
 * @returns {Promise<void>}
 */
export async function updateCommitQuality({
  providerName,
  model,
  score,
  filepath = DEFAULT_CATALOG_PATH,
}) {
  const models = await loadModels(filepath);
  if (!_.some(models, { providerName, model })) {
    throw new Error(
      `Unknown model ${providerName}/${model}, it is not in the Catalog`,
    );
  }

  const content = await read(filepath);
  const path = [providerName, model, 'quality', 'commit'];
  const edits = modify(content, path, score, FORMAT);
  await write(applyEdits(content, edits), filepath);
}
