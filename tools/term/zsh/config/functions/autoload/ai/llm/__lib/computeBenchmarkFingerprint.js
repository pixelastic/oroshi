import { createHash } from 'node:crypto';
import path from 'node:path';
import { _ } from 'golgoth';
import { glob, read } from 'firost';
import { PROBLEMS_PATH } from './problemsPath.js';

// Length of the fingerprint in hexadecimal characters
const FINGERPRINT_LENGTH = 16;

/**
 * Hash the benchmark: the content of every file of the problems folder, and the attempt count
 * A measure is stale when the fingerprint stored with it differs from this one
 * @param {object} options - Options
 * @param {number} options.attempts - Number of calls per problem
 * @param {string} [options.directory] - Folder that holds one folder per problem
 * @returns {Promise<string>} The fingerprint, in hexadecimal
 */
export async function computeBenchmarkFingerprint({
  attempts,
  directory = PROBLEMS_PATH,
}) {
  const files = _.sortBy(
    await glob(`${directory}/**/*`, { directories: false }),
  );
  const contents = await Promise.all(_.map(files, (file) => read(file)));

  const hash = createHash('sha256');
  hash.update(`attempts:${attempts}\n`);
  _.each(files, (file, index) => {
    // The path is part of the hash, so that moving a file changes it
    hash.update(`${path.relative(directory, file)}\n${contents[index]}\n`);
  });
  return hash.digest('hex').slice(0, FINGERPRINT_LENGTH);
}
