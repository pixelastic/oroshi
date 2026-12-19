import { DEFAULT_CATALOG_PATH } from './catalogPath.js';
import { editCatalog } from './editCatalog.js';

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
  await editCatalog({
    filepath,
    assertModel: { providerName, model },
    edits: [{ path: [providerName, model, 'quality', 'commit'], value: score }],
  });
}
