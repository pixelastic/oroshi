import { _ } from 'golgoth';

const languages = [
  { tag: 'fre', aliases: ['fr', 'fre', 'fra'], title: 'Français' },
  { tag: 'eng', aliases: ['en', 'eng'], title: 'English' },
];

/**
 * Resolve a language code to its technical tag and its title in that language
 * @param {string} lang - Language code, like fr, fre, fra or en
 * @returns {{tag: string, title: string}} Technical tag and native title
 * @throws {Error} When the language is unknown
 */
export function resolveLanguage(lang) {
  const code = _.toLower(lang);
  const language = _.find(languages, ({ aliases }) =>
    _.includes(aliases, code),
  );
  if (!language) {
    throw new Error(`Unknown subtitle language: ${lang}`);
  }

  return _.pick(language, ['tag', 'title']);
}
