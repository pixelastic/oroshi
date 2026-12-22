// Fence names that are not the name of their language in the Neovim rules
const ALIASES = {
  cjs: 'javascript',
  docker: 'dockerfile',
  golang: 'go',
  js: 'javascript',
  md: 'markdown',
  mjs: 'javascript',
  py: 'python',
  rs: 'rust',
  ts: 'typescript',
  tsx: 'typescript',
  yml: 'yaml',
};
// Treesitter parsers not named after their language
const PARSERS = {
  jsx: ['javascript'],
  markdown: ['markdown', 'markdown_inline'],
  typescript: ['tsx'],
};

export let __;

/**
 * Give the style of a highlight.js scope, from the rule of its Neovim group
 * A dotted scope without a group uses its parent, like title.function → title
 * @param {string} scope - highlight.js scope, like title.function
 * @param {string} language - Fence name of the block
 * @param {object} data - Content of the data files
 * @param {object} data.scopeGroups - Map of scope → Neovim group
 * @param {object} data.neovimSyntax - Neovim rules, by language
 * @param {object} data.colors - Palette, by color name
 * @returns {{color: string, bold?: boolean, italic?: boolean}|undefined} Style, undefined for plain text
 */
export function getStyle(scope, language, data) {
  const languageKey = ALIASES[language] || language;
  const group =
    data.scopeGroups[`${languageKey}:${scope}`] || data.scopeGroups[scope];
  if (!group) {
    const dotIndex = scope.lastIndexOf('.');
    if (dotIndex === -1) {
      return undefined;
    }
    return getStyle(scope.slice(0, dotIndex), language, data);
  }

  const rule = __.getRule(group, languageKey, data.neovimSyntax);
  const color = data.colors[rule?.color]?.hex;
  if (!color) {
    return undefined;
  }

  return {
    color,
    ...(rule.bold && { bold: true }),
    ...(rule.italic && { italic: true }),
  };
}

__ = {
  /**
   * Give the rule of a group, the one of the language first
   * Treesitter rules of a language are suffixed by its parser, and Neovim links
   * captures to groups, like @keyword.lua to Keyword
   * @param {string} group - Neovim group, like Keyword or @property
   * @param {string} language - Language of the Neovim rules
   * @param {object} neovimSyntax - Neovim rules, by language
   * @returns {object|undefined} Rule, undefined when the group has none
   */
  getRule(group, language, neovimSyntax) {
    const capture = group.startsWith('@') ? group : `@${group.toLowerCase()}`;
    const parsers = PARSERS[language] || [language];
    const names = [...parsers.map((parser) => `${capture}.${parser}`), group];

    const languageRules = neovimSyntax[language] || {};
    const name = names.find((candidate) => languageRules[candidate]);
    return languageRules[name] || neovimSyntax.default[group];
  },
};
