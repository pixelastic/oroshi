/* global h */
import { highlightCode } from './highlight.js';
import { readData } from './readData.js';
import { getStyle } from './styles.js';

export let __;

/**
 * Draw the code blocks of replies with the colors of our palette
 * @param {Function} on - Adds a hook on an engine event
 */
export const register = (on) => {
  // Data files, read on the first need
  let pendingData;
  // Highlighted lines of past blocks, so a redraw does not highlight again
  const cache = new Map();

  on('session.start', async ($, e, next) => {
    // A failed read leaves the blocks native, but the session starts anyway
    pendingData ||= readData($);
    await pendingData.catch(() => {});
    return next(e);
  });

  on('ui.render', { component: 'CodeBlock' }, async ($, e, next) => {
    const { language, source, isClosed } = e.props;
    if (e.surface !== 'terminal' || !isClosed) {
      return next(e);
    }

    try {
      pendingData ||= readData($);
      const data = await pendingData;
      const key = `${language}\n${source}`;
      if (!cache.has(key)) {
        const styleOf = (scope) => getStyle(scope, language, data);
        cache.set(key, highlightCode(source, language, styleOf));
      }

      const lines = cache.get(key);
      if (!lines) {
        return next(e);
      }
      return __.drawLines($.ui.resolve(e), lines);
    } catch {
      return next(e);
    }
  });
};

__ = {
  /**
   * Build the tree of a highlighted block
   * @param {object} elements - Elements of the surface
   * @param {Function} elements.Box - Container of the rows
   * @param {Function} elements.Text - Row, and styled run inside a row
   * @param {Array} lines - Tokens of each line
   * @returns {object} Tree, one row per line
   */
  drawLines(elements, lines) {
    const { Box, Text } = elements;
    const rows = lines.map((tokens) => {
      // An empty Text takes no row
      if (tokens.length === 0) {
        return h(Text, {}, ' ');
      }
      const spans = tokens.map(({ text, ...style }) =>
        style.color ? h(Text, style, text) : text,
      );
      return h(Text, {}, ...spans);
    });

    return h(Box, { flexDirection: 'column' }, ...rows);
  },
};
