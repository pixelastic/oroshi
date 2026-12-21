import { text } from 'node:stream/consumers';
import { _ } from 'golgoth';
import { consoleError, exit } from 'firost';
import { segmentsToSrt } from './segmentsToSrt.js';

try {
  const { segments } = JSON.parse(await text(process.stdin));
  if (!_.isArray(segments)) {
    throw new Error('The transcription has no segments');
  }
  process.stdout.write(segmentsToSrt(segments));
} catch (error) {
  consoleError(error.message);
  exit(1);
}
