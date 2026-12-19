import { fileURLToPath } from 'node:url';

/** Path of the real Catalog file */
export const DEFAULT_CATALOG_PATH = fileURLToPath(
  new URL('../__data/models.jsonc', import.meta.url),
);
