import { parseArgs } from 'node:util';
import { resolveLanguage } from '../../../audio/subtitle/__lib/resolveLanguage.js';

/**
 * Parse the --subtitlePath, --subtitleLang, --subtitleName, --english and
 * --french options
 * @param {string[]} args - Command line arguments
 * @returns {{path?: string, tag?: string, title?: string}} Parsed options. The
 * name overrides the title of the language, and --subtitleLang overrides the
 * --english and --french shortcuts
 * @throws {Error} When both --english and --french are given
 */
export function parseSubtitleOptions(args) {
  const { values } = parseArgs({
    args,
    strict: false,
    options: {
      subtitlePath: { type: 'string' },
      subtitleLang: { type: 'string' },
      subtitleName: { type: 'string' },
      english: { type: 'boolean' },
      french: { type: 'boolean' },
    },
  });
  const { subtitlePath, subtitleLang, subtitleName, english, french } = values;
  if (english && french) {
    throw new Error('--english and --french cannot be used together');
  }

  const code = subtitleLang || (english && 'en') || (french && 'fr');
  const language = code ? resolveLanguage(code) : {};

  return {
    path: subtitlePath,
    tag: language.tag,
    title: subtitleName ?? language.title,
  };
}
