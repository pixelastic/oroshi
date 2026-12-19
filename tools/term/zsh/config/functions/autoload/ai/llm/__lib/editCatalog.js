import { _ } from 'golgoth';
import { read, write } from 'firost';
import { applyEdits, modify } from 'jsonc-parser';
import { DEFAULT_CATALOG_PATH } from './catalogPath.js';
import { loadModels } from './loadModels.js';

// Edits go through jsonc-parser to keep the comments of the Catalog
const FORMAT = { formattingOptions: { insertSpaces: true, tabSize: 2 } };

/**
 * Set values in the Catalog file, one after the other, keeping its comments
 * @param {object} options - Options
 * @param {object[]} options.edits - Path and value of each edit
 * @param {{providerName: string, model: string}} [options.assertModel] - When set, the Model that must be in the Catalog, or nothing is written
 * @param {string} [options.filepath] - Path of the Catalog file
 * @returns {Promise<void>}
 */
export async function editCatalog({
  edits,
  assertModel,
  filepath = DEFAULT_CATALOG_PATH,
}) {
  if (assertModel) {
    const { providerName, model } = assertModel;
    if (!_.some(await loadModels(filepath), { providerName, model })) {
      throw new Error(
        `Unknown model ${providerName}/${model}, it is not in the Catalog`,
      );
    }
  }

  const content = await read(filepath);
  const edited = _.reduce(
    edits,
    (text, { path, value }) =>
      applyEdits(text, modify(text, path, value, FORMAT)),
    content,
  );
  await write(edited, filepath);
}
