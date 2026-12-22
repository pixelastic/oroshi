/* global h */
import { getDiffRows } from './diff.js';
import { highlightCode } from './highlight.js';
import { readData } from './readData.js';
import { getStyle } from './styles.js';

export let __;

/**
 * Draw the code blocks of replies and the diffs of Edit and Write with the
 * colors of our palette
 * @param {Function} on - Adds a hook on an engine event
 */
export const register = (on) => {
  // Data files, read on the first need
  let pendingData;
  // Highlighted lines of past blocks, so a redraw does not highlight again
  const cache = new Map();
  // Rows of past diffs, by tool call, so a redraw does not highlight again
  const diffCache = new Map();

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

  on('ui.render', { component: 'ToolUse' }, async ($, e, next) => {
    const { tool, tool_use_id: id, isErrored, output } = e.props;
    const isDiffTool = tool === 'Edit' || tool === 'Write';
    // A call without a patch yet has nothing to draw, nor to read data for
    if (
      e.surface !== 'terminal' ||
      !isDiffTool ||
      isErrored ||
      !output?.structuredPatch?.length
    ) {
      return next(e);
    }

    try {
      pendingData ||= readData($);
      const data = await pendingData;
      if (!diffCache.has(id)) {
        diffCache.set(id, __.getDiffRows(output, data));
      }

      const elements = $.ui.resolve(e);
      const diff = __.drawDiff(elements, diffCache.get(id), data.colors);
      // With an empty patch, the native row keeps its header and draws no diff
      const header = await next({
        ...e,
        props: { ...e.props, output: { ...output, structuredPatch: [] } },
      });
      return h(elements.Box, { flexDirection: 'column' }, header, diff);
    } catch {
      return next(e);
    }
  });
};

__ = {
  /**
   * Build the tree of the rows of a diff
   * @param {object} elements - Elements of the surface
   * @param {Function} elements.Box - Container of the rows, and row
   * @param {Function} elements.Text - Gutter, code, and styled run of code
   * @param {Array} rows - Rows of the diff
   * @param {object} colors - Palette, by color name
   * @returns {object} Tree, one row per line
   */
  drawDiff(elements, rows, colors) {
    const { Box, Text } = elements;
    const signStyles = {
      '+': { background: 'diffAdded', color: colors['green-7']?.hex },
      '-': { background: 'diffRemoved', color: colors['red-8']?.hex },
    };
    const width = Math.max(...rows.map(({ number }) => String(number).length));

    const boxes = rows.map(({ number, sign, tokens }) => {
      const { background, color } = signStyles[sign] || {};
      const gutter = `${String(number).padStart(width)} ${sign} `;
      return h(
        Box,
        { ...(background && { backgroundColor: background }) },
        // The gutter keeps its width when the code wraps
        h(Box, { flexShrink: 0 }, h(Text, { ...(color && { color }) }, gutter)),
        __.drawLine(Text, tokens),
      );
    });

    return h(Box, { flexDirection: 'column', paddingLeft: 2 }, ...boxes);
  },

  /**
   * Build the text of one highlighted line
   * @param {Function} Text - Line, and styled run inside the line
   * @param {Array} tokens - Tokens of the line
   * @returns {object} Tree of the line
   */
  drawLine(Text, tokens) {
    // An empty Text takes no row
    if (tokens.length === 0) {
      return h(Text, {}, ' ');
    }
    const spans = tokens.map(({ text, ...style }) =>
      style.color ? h(Text, style, text) : text,
    );
    return h(Text, {}, ...spans);
  },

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
    const rows = lines.map((tokens) => __.drawLine(Text, tokens));

    return h(Box, { flexDirection: 'column' }, ...rows);
  },

  // Listed here so tests can spy on it
  getDiffRows,
};
