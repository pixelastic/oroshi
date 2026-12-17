import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { _ } from 'golgoth';
import { glob, read, readJson } from 'firost';

export let __;

const PROBLEMS_PATH = fileURLToPath(
  new URL('../__data/problems', import.meta.url),
);
// Files of a problem folder that the sandbox does not need
const NON_TEST_FILES = ['statement.md', 'problem.json'];

/**
 * Read the benchmark problems from their folders, in the order of the folders
 * @param {string} [directory] - Folder that holds one folder per problem
 * @returns {Promise<object[]>} One per problem: name, statement, runtime, answerFile, testCount and testFiles (map of file name to content)
 */
export async function loadProblems(directory = PROBLEMS_PATH) {
  const folders = _.sortBy(await glob(`${directory}/*/`));
  return Promise.all(_.map(folders, (folder) => __.loadProblem(folder)));
}

__ = {
  /**
   * Read one problem folder
   * @param {string} folder - Path of the folder
   * @returns {Promise<object>} The problem
   */
  async loadProblem(folder) {
    const { runtime, answerFile, testCount } = await readJson(
      `${folder}/problem.json`,
    );
    const files = await glob(`${folder}/*`);
    const testPaths = _.reject(files, (file) =>
      _.includes(NON_TEST_FILES, path.basename(file)),
    );
    const testContents = await Promise.all(
      _.map(testPaths, (file) => read(file)),
    );

    return {
      // The order prefix of the folder name is not part of the name
      name: _.replace(path.basename(folder), /^\d+-/, ''),
      statement: _.trim(await read(`${folder}/statement.md`)),
      runtime,
      answerFile,
      testCount,
      testFiles: _.chain(testPaths)
        .map((file) => path.basename(file))
        .zipObject(testContents)
        .value(),
    };
  },
};
