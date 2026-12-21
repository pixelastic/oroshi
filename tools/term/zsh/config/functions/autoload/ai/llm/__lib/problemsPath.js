import { fileURLToPath } from 'node:url';

/** Path of the folder that holds the benchmark problems */
export const PROBLEMS_PATH = fileURLToPath(
  new URL('../__data/problems', import.meta.url),
);
