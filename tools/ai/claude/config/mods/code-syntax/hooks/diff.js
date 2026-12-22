import { highlightCode } from './highlight.js';
import { isCreatedFile } from './isCreatedFile.js';
import { getStyle } from './styles.js';

export let __;

/**
 * Turn the result of Edit or Write into numbered and highlighted rows
 * @param {object} [output] - Result of the tool call, or its error text
 * @param {string} output.filePath - File changed, which gives the language
 * @param {Array} output.structuredPatch - Hunks of the change
 * @param {string} [output.type] - 'create' for a new file, which has no hunk
 * @param {string} [output.content] - Content written by Write
 * @param {object} data - Content of the data files
 * @returns {Array<{number: number, sign: string, tokens: Array}>|undefined}
 * Rows of all hunks, sign being '+', '-' or ' ', or all lines of a new file.
 * Undefined without a patch or new content
 */
export function getDiffRows(output, data) {
  const isCreated = isCreatedFile(output);
  if (!isCreated && !output?.structuredPatch?.length) {
    return undefined;
  }

  const language = __.getLanguage(output.filePath);
  const styleOf = (scope) => getStyle(scope, language, data);
  if (isCreated) {
    return __.getFileRows(output.content, language, styleOf);
  }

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
   * Build the rows of a new file
   * @param {string} content - Content of the file
   * @param {string} language - Language of the file
   * @param {Function} styleOf - Gives the style of a scope
   * @returns {Array} Rows of the file, without a sign
   */
  getFileRows(content, language, styleOf) {
    // The last newline ends the last line, it does not start one more
    const lines = content.replace(/\n$/, '').split('\n');
    return __.getTokens(lines, language, styleOf).map((tokens, index) => ({
      number: index + 1,
      sign: ' ',
      tokens,
    }));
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
      const sideLines = lines
        .filter((line) => !line.startsWith(skippedSign))
        .map((line) => line.slice(1));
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
   * Highlight lines of code, like one side of a hunk
   * @param {string[]} lines - Lines, without their patch sign
   * @param {string} language - Language of the file
   * @param {Function} styleOf - Gives the style of a scope
   * @returns {Array<Array<object>>} Tokens of each line, uncolored when the
   * language can not be highlighted
   */
  getTokens(lines, language, styleOf) {
    const code = lines.join('\n');
    // Language "plaintext" has no scope, so it only splits the lines
    return (
      highlightCode(code, language, styleOf) ||
      highlightCode(code, 'plaintext', styleOf)
    );
  },
};
