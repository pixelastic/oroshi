import { writeFile } from 'node:fs/promises';
import { dirname } from 'node:path';
import { mkdirp } from 'firost';

/**
 * Save the binary content of a download, and create its folder if needed
 * @param {string} filepath - Absolute path of the file
 * @param {Buffer} content - Bytes of the file
 * @returns {Promise<string>} Path of the file
 */
export async function saveDownload(filepath, content) {
  await mkdirp(dirname(filepath));
  // firost write only accepts strings, and a PDF or a PNG is binary
  await writeFile(filepath, content);
  return filepath;
}
