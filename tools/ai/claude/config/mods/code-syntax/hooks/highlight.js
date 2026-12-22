import hljs from '../vendor/highlight.min.js';
import dockerfile from '../vendor/languages/dockerfile.min.js';
import vim from '../vendor/languages/vim.min.js';
import { treeGrammar } from './treeGrammar.js';

// Languages of our Neovim rules that the common set does not have
hljs.registerLanguage('dockerfile', dockerfile);
hljs.registerLanguage('vim', vim);
// Output of the tree command, without a grammar in highlight.js
hljs.registerLanguage('tree', treeGrammar);

export let __;

/**
 * Split code into lines of styled tokens
 * @param {string} code - Source code
 * @param {string} language - Language name or alias
 * @param {Function} styleOf - Gives the style of a scope, or undefined
 * @returns {Array<Array<object>>|undefined} Tokens of each line, as
 * { text, color, bold, italic }. Undefined when the language is unknown or
 * highlight.js fails
 */
export function highlightCode(code, language, styleOf) {
  if (!hljs.getLanguage(language)) {
    return undefined;
  }

  // A terminal cell can't hold a tab
  const result = hljs.highlight(code.replaceAll('\t', '    '), {
    language,
    ignoreIllegals: true,
  });
  // highlight.js does not throw: it returns a tree cut at the failure
  if (result.errorRaised) {
    return undefined;
  }

  const lines = [[]];
  __.addNode(lines, result._emitter.rootNode, undefined, styleOf);
  return lines;
}

__ = {
  /**
   * Append the tokens of a highlight.js node to the lines
   * @param {Array} lines - Lines to complete
   * @param {object|string} node - Node of the token tree, or its text
   * @param {object} [style] - Style inherited from the parent nodes
   * @param {Function} styleOf - Gives the style of a scope
   */
  addNode(lines, node, style, styleOf) {
    if (typeof node === 'string') {
      __.addText(lines, node, style);
      return;
    }

    const nodeStyle = (node.scope && styleOf(node.scope)) || style;
    node.children.forEach((child) => {
      __.addNode(lines, child, nodeStyle, styleOf);
    });
  },

  /**
   * Append a text to the lines, merged with the previous token of same style
   * @param {Array} lines - Lines to complete
   * @param {string} text - Text, may span several lines
   * @param {object} [style] - Style of the text
   */
  addText(lines, text, style) {
    text.split('\n').forEach((part, index) => {
      if (index > 0) {
        lines.push([]);
      }
      if (!part) {
        return;
      }

      const line = lines.at(-1);
      const previous = line.at(-1);
      const isSameStyle =
        previous &&
        previous.color === style?.color &&
        previous.bold === style?.bold &&
        previous.italic === style?.italic;
      if (isSameStyle) {
        previous.text += part;
        return;
      }
      line.push({ text: part, ...style });
    });
  },
};
