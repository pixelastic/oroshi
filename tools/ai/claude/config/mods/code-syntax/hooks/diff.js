import { highlightCode } from './highlight.js';
import { getStyle } from './styles.js';

export let __;

/**
 * Turn the result of Edit or Write into numbered and highlighted rows
 * @param {object} [output] - Result of the tool call, or its error text
 * @param {string} output.filePath - File changed, which gives the language
 * @param {Array} output.structuredPatch - Hunks of the change
 * @param {object} data - Content of the data files
 * @returns {Array<{number: number, sign: string, tokens: Array}>|undefined}
 * Rows of all hunks, sign being '+', '-' or ' '. Undefined without a patch
 */
export function getDiffRows(output, data) {
  if (!output?.structuredPatch?.length) {
    return undefined;
  }

  const language = __.getLanguage(output.filePath);
  const styleOf = (scope) => getStyle(scope, language, data);

  return output.structuredPatch.flatMap((hunk) =>
    __.getHunkRows(hunk, language, styleOf),
  );
}

__ = {
  /**
   * Give the language of a file: its extension, else its name, like Dockerfile
   * @param {string} filePath - Path of the file
   * @returns {string} Language name or alias, maybe unknown
   */
  getLanguage(filePath) {
    const basename = filePath.split('/').at(-1);
    return basename.split('.').at(-1).toLowerCase();
  },

  /**
   * Build the rows of one hunk
   * @param {object} hunk - { oldStart, newStart, lines }
   * @param {string} language - Language of the file
   * @param {Function} styleOf - Gives the style of a scope
   * @returns {Array} Rows of the hunk
   */
  getHunkRows(hunk, language, styleOf) {
    // Drop the "\ No newline at end of file" notes
    const lines = hunk.lines.filter((line) => !line.startsWith('\\'));
    // Each side is highlighted apart, so removed code never colors added code
    const getSide = (skippedSign) => {
      const sideLines = lines.filter((line) => !line.startsWith(skippedSign));
      return __.getTokens(sideLines, language, styleOf);
    };
    const oldTokens = getSide('+');
    const newTokens = getSide('-');

    let oldNumber = hunk.oldStart;
    let newNumber = hunk.newStart;
    let oldIndex = 0;
    let newIndex = 0;

    return lines.map((line) => {
      const sign = line[0];
      if (sign === '-') {
        return { number: oldNumber++, sign, tokens: oldTokens[oldIndex++] };
      }
      if (sign === ' ') {
        oldNumber++;
        oldIndex++;
      }
      return { number: newNumber++, sign, tokens: newTokens[newIndex++] };
    });
  },

  /**
   * Highlight the lines of one side of a hunk
   * @param {string[]} lines - Patch lines, sign included
   * @param {string} language - Language of the file
   * @param {Function} styleOf - Gives the style of a scope
   * @returns {Array<Array<object>>} Tokens of each line, uncolored when the
   * language can not be highlighted
   */
  getTokens(lines, language, styleOf) {
    const code = lines.map((line) => line.slice(1)).join('\n');
    // Language "plaintext" has no scope, so it only splits the lines
    return (
      highlightCode(code, language, styleOf) ||
      highlightCode(code, 'plaintext', styleOf)
    );
  },
};
