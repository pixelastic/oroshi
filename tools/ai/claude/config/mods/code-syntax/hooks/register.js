/* global h */
import { getDiffRows } from './diff.js';
import { highlightCode } from './highlight.js';
import { isCreatedFile } from './isCreatedFile.js';
import { readData } from './readData.js';
import { getStyle } from './styles.js';

// Lines of a new file shown before the view is expanded, like the native row
const CREATED_LINES = 10;

export let __;

/**
 * Draw the code blocks of replies, and the diffs and new files of Edit and Write,
 * with the colors of our palette
 * @param {Function} on - Adds a hook on an engine event
 */
export const register = (on) => {
  // Data files, read on the first need
  let pendingData;
  // Highlighted lines of past blocks, so a redraw does not highlight again
  const cache = new Map();
  // Rows of past diffs, by tool call and view, so a redraw does not highlight
  // again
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

  // The result of a tool is its own block, under the header of the call
  on('ui.render', { component: 'ToolResult' }, async ($, e, next) => {
    const { tool, tool_use_id: id, isErrored, isExpanded, output } = e.props;
    const isDiffTool = tool === 'Edit' || tool === 'Write';
    const isCreated = isCreatedFile(output);
    // A call without a patch or a new file has nothing to draw, nor to read
    // data for
    if (
      e.surface !== 'terminal' ||
      !isDiffTool ||
      isErrored ||
      !(isCreated || output?.structuredPatch?.length)
    ) {
      return next(e);
    }

    try {
      pendingData ||= readData($);
      const data = await pendingData;
      const key = `${id} ${Boolean(isExpanded)}`;
      if (!diffCache.has(key)) {
        const limit = isCreated && !isExpanded ? CREATED_LINES : Infinity;
        const { shown, hiddenCount } = __.cutOutput(output, limit);
        const rows = __.getDiffRows(shown, data);
        diffCache.set(key, { rows, hiddenCount });
      }

      const { rows, hiddenCount } = diffCache.get(key);
      return __.drawDiff($.ui.resolve(e), rows, data.colors, hiddenCount);
    } catch {
      return next(e);
    }
  });
};

__ = {
  /**
   * Keep the first lines of the content of a new file, so hidden lines are not
   * highlighted
   * @param {object} output - Result of the tool call
   * @param {number} limit - Lines to keep, Infinity keeps the whole result
   * @returns {{shown: object, hiddenCount: number}} Result to draw, and count of
   * the lines left out
   */
  cutOutput(output, limit) {
    if (limit === Infinity) {
      return { shown: output, hiddenCount: 0 };
    }
    // Each line keeps its newline, so an empty last line is not lost
    const lines = output.content.match(/[^\n]*\n|[^\n]+$/g);
    const content = lines.slice(0, limit).join('');
    return {
      shown: { ...output, content },
      hiddenCount: Math.max(lines.length - limit, 0),
    };
  },

  /**
   * Build the tree of the rows of a diff
   * @param {object} elements - Elements of the surface
   * @param {Function} elements.Box - Container of the rows, and row
   * @param {Function} elements.Text - Gutter, code, and styled run of code
   * @param {Array} rows - Rows of the diff
   * @param {object} colors - Palette, by color name
   * @param {number} hiddenCount - Lines left out after the rows
   * @returns {object} Tree, one row per line
   */
  drawDiff(elements, rows, colors, hiddenCount) {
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

    if (hiddenCount > 0) {
      const unit = hiddenCount === 1 ? 'line' : 'lines';
      boxes.push(h(Text, {}, `… +${hiddenCount} ${unit}`));
    }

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
