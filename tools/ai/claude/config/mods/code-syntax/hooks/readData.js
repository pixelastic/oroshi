/**
 * Read the translation table, the Neovim rules and the palette
 * @param {object} $ - Engine interface
 * @returns {Promise<object>} { scopeGroups, neovimSyntax, colors }
 */
export async function readData($) {
  const themeDirectory = `${$.plugin.root}/../../../../../term/zsh/config/theming/dist`;
  const [table, neovimSyntax, colors] = await Promise.all([
    $.fs.read(`${$.plugin.root}/code-syntax.jsonc`),
    $.fs.read(`${themeDirectory}/neovim-syntax.json`),
    $.fs.read(`${themeDirectory}/colors.json`),
  ]);

  return {
    // JSON.parse does not accept the comments of the table
    scopeGroups: JSON.parse(table.replace(/^\s*\/\/.*$/gm, '')),
    neovimSyntax: JSON.parse(neovimSyntax),
    colors: JSON.parse(colors),
  };
}
