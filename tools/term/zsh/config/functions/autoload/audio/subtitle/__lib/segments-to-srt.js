import { _ } from 'golgoth';
import { consoleError, exit } from 'firost';
import { segmentsToSrt } from './segmentsToSrt.js';

/**
 * Read all of stdin
 * @returns {Promise<string>} Content of stdin
 */
async function readStdin() {
  const chunks = [];
  for await (const chunk of process.stdin) {
    chunks.push(chunk);
  }
  return Buffer.concat(chunks).toString('utf8');
}

try {
  const { segments } = JSON.parse(await readStdin());
  if (!_.isArray(segments)) {
    throw new Error('The transcription has no segments');
  }
  process.stdout.write(segmentsToSrt(segments));
} catch (error) {
  consoleError(error.message);
  exit(1);
}
