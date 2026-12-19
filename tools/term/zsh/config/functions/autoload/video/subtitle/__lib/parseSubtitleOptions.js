import { parseArgs } from 'node:util';
import { resolveLanguage } from '../../../audio/subtitle/__lib/resolveLanguage.js';

/**
 * Parse the --subtitlePath, --subtitleLang and --subtitleName options
 * @param {string[]} args - Command line arguments
 * @returns {{path?: string, tag?: string, title?: string}} Parsed options. The
 * name overrides the title of the language
 */
export function parseSubtitleOptions(args) {
  const { values } = parseArgs({
    args,
    strict: false,
    options: {
      subtitlePath: { type: 'string' },
      subtitleLang: { type: 'string' },
      subtitleName: { type: 'string' },
    },
  });
  const { subtitlePath, subtitleLang, subtitleName } = values;

  const language = subtitleLang ? resolveLanguage(subtitleLang) : {};

  return {
    path: subtitlePath,
    tag: language.tag,
    title: subtitleName ?? language.title,
  };
}
