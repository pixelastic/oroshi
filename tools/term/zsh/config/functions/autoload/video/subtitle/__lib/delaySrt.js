import { exists, read, write } from 'firost';
import { parse, serialize, shift } from './srt/index.js';

/**
 * Shift every cue of an SRT file, and rewrite the file. A cue pushed before
 * zero is clamped to zero, and a cue that ends before zero is dropped.
 * @param {string} filepath - Path to the SRT file
 * @param {number} seconds - Delay, negative to move earlier
 * @returns {Promise<void>}
 * @throws {Error} When the file does not exist
 */
export async function delaySrt(filepath, seconds) {
  if (!(await exists(filepath))) {
    throw new Error(`Cannot find ${filepath}`);
  }

  const cues = parse(await read(filepath));
  const delayed = shift(cues, Math.round(seconds * 1000));
  await write(serialize(delayed), filepath);
}
