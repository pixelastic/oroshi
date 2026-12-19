import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { _ } from 'golgoth';
import { glob, read } from 'firost';

export let __;

const PAIRS_PATH = fileURLToPath(
  new URL('../__data/rigged-pairs', import.meta.url),
);

/**
 * Read the rigged pairs from their folders, in the order of the folders
 * @param {string} [directory] - Folder that holds one folder per pair
 * @returns {Promise<object[]>} One per pair: id, diff, good (a correct commit message) and bad (a deliberately bad one)
 */
export async function loadRiggedPairs(directory = PAIRS_PATH) {
  const folders = _.sortBy(await glob(`${directory}/*/`));
  return Promise.all(_.map(folders, (folder) => __.loadPair(folder)));
}

__ = {
  /**
   * Read one pair folder
   * @param {string} folder - Path of the folder
   * @returns {Promise<object>} The pair
   */
  async loadPair(folder) {
    return {
      id: path.basename(folder),
      diff: await read(`${folder}/diff.txt`),
      good: _.trim(await read(`${folder}/good.txt`)),
      bad: _.trim(await read(`${folder}/bad.txt`)),
    };
  },
};
