/**
 * Give the style of a highlight.js scope, from the rule of its Neovim group
 * A dotted scope without a group uses its parent, like title.function → title
 * @param {string} scope - highlight.js scope, like title.function
 * @param {object} data - Content of the data files
 * @param {object} data.scopeGroups - Map of scope → Neovim group
 * @param {object} data.neovimSyntax - Neovim rules, by language
 * @param {object} data.colors - Palette, by color name
 * @returns {{color: string, bold?: boolean, italic?: boolean}|undefined} Style, undefined for plain text
 */
export function getStyle(scope, data) {
  const group = data.scopeGroups[scope];
  if (!group) {
    const dotIndex = scope.lastIndexOf('.');
    if (dotIndex === -1) {
      return undefined;
    }
    return getStyle(scope.slice(0, dotIndex), data);
  }

  const rule = data.neovimSyntax.default[group];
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
