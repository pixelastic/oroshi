import { _ } from 'golgoth';
import { loadModels } from './loadModels.js';
import { parseModelPath } from './parseModelPath.js';

/**
 * Find a Model in the Catalog from its full path
 * @param {object} options - Options
 * @param {string} options.path - Full path of the Model, like together/openai/gpt-oss-120b
 * @param {string} [options.catalogPath] - Path of the Catalog file, defaults to the real one
 * @returns {Promise<object>} The Catalog entry of the Model, as loadModels returns it
 */
export async function findCatalogModel({ path, catalogPath }) {
  const { providerName, model } = parseModelPath(path);
  const entry = _.find(await loadModels(catalogPath), { providerName, model });
  if (!entry) {
    throw new Error(
      `Unknown model ${path}, it is not in the Catalog. List the Models with llm-model-list --all`,
    );
  }
  return entry;
}
