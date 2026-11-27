import { join, resolve } from 'node:path';
import { slugify } from '@oroshi/google/slugify.js';

/**
 * Find where to save a downloaded Deck or Slide
 * @param {object} options - What is downloaded
 * @param {string} options.deckTitle - Title of the Deck, for the default name
 * @param {string} options.extension - Extension of the file, without the dot
 * @param {number} [options.slideIndex] - 1-based index of the Slide, for a Slide
 * @param {string} [options.output] - Destination chosen by the user, wins over the default name
 * @returns {string} Absolute path of the file. The default is in the current directory
 */
export function buildDownloadPath(options) {
  const { deckTitle, extension, slideIndex, output } = options;

  if (output) {
    return resolve(process.cwd(), output);
  }

  const suffix = slideIndex ? `-slide-${slideIndex}` : '';
  return join(process.cwd(), `${slugify(deckTitle)}${suffix}.${extension}`);
}
