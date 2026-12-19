import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { _ } from 'golgoth';
import { glob, read } from 'firost';

export let __;

const FIXTURES_PATH = fileURLToPath(
  new URL('../__data/commit-fixtures', import.meta.url),
);

/**
 * Read the commit fixtures from their folders, in the order of the folders
 * @param {string} [directory] - Folder that holds one folder per fixture
 * @returns {Promise<object[]>} One per fixture: id, input (the exact prompt and diff sent to the Models) and reference (the reference commit message)
 */
export async function loadCommitFixtures(directory = FIXTURES_PATH) {
  const folders = _.sortBy(await glob(`${directory}/*/`));
  return Promise.all(_.map(folders, (folder) => __.loadFixture(folder)));
}

__ = {
  /**
   * Read one fixture folder
   * @param {string} folder - Path of the folder
   * @returns {Promise<object>} The fixture
   */
  async loadFixture(folder) {
    return {
      id: path.basename(folder),
      input: await read(`${folder}/input.txt`),
      reference: _.trim(await read(`${folder}/reference.txt`)),
    };
  },
};
