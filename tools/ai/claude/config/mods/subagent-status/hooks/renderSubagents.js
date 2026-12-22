// The mod runs in the engine sandbox, with no access to lodash: it uses native
// array methods
export let __;

// Character the statusline script prints where the icons go
const MARKER = '\u2042';
// The statusline script joins and pads its segments with no-break spaces
const SEPARATOR = '\u00a0';
const ACTIVE_STATUSES = ['pending', 'running', 'waiting'];

/**
 * Replace the sub-agent marker of a status line with one icon per active agent,
 * keeping the right part of the line in place.
 * A text without marker stays unchanged. With no active agent, the marker leaves
 * and the padding grows.
 * @param {string} text - Status line, with ANSI colors
 * @param {object[]} agents - Agents as `$.agent.list()` gives them
 * @param {object} theme - `icon`, and `colors` as ANSI numbers
 * @returns {string} Status line to draw
 */
export function renderSubagents(text, agents, theme) {
  if (!text.includes(MARKER)) {
    return text;
  }

  const icons = agents
    .filter(({ status }) => ACTIVE_STATUSES.includes(status))
    .map((agent) => __.drawIcon(agent, theme))
    .join('');

  if (icons === '') {
    // The marker leaves with one separator: both columns go to the padding
    return __.removeMarker(__.resizePadding(text, 2));
  }

  const addedColumns = __.countColumns(icons) - 1;
  return __.resizePadding(text, -addedColumns).replace(MARKER, () => icons);
}

__ = {
  /**
   * Draw the icon of one agent, in the color of its status and description
   * @param {object} agent - Active agent
   * @param {string} agent.status - Where its loop stands
   * @param {string} agent.description - Task description
   * @param {object} theme - Icon and colors
   * @param {string} theme.icon - Sub-agent icon
   * @param {object} theme.colors - ANSI colors
   * @returns {string} Colored icon, resetting only the foreground
   */
  drawIcon({ status, description }, { icon, colors }) {
    const start = description.toLowerCase();
    let color = colors.running;
    if (status === 'pending') {
      color = colors.pending;
    } else if (start.startsWith('code review')) {
      color = colors.reviewCode;
    } else if (start.startsWith('spec review')) {
      color = colors.reviewSpec;
    }
    return `\x1b[38;5;${color}m${icon}\x1b[39m`;
  },

  /**
   * Count the terminal columns of a text, ignoring its colors
   * @param {string} text - Text with ANSI colors
   * @returns {number} Columns, a nerd font glyph (private use area) taking two
   */
  countColumns(text) {
    // eslint-disable-next-line no-control-regex
    const visible = text.replace(/\x1b\[[0-9;]*m/g, '');
    const glyphs = visible.match(/\p{Co}/gu) || [];
    return [...visible].length + glyphs.length;
  },

  /**
   * Resize the padding, the longest run of separators, keeping one at least.
   * A line without a right part has no padding, only single separators.
   * @param {string} text - Status line
   * @param {number} columns - Columns to add, negative to remove
   * @returns {string} Resized status line
   */
  resizePadding(text, columns) {
    const runs = [...text.matchAll(new RegExp(`${SEPARATOR}+`, 'g'))];
    const padding = runs.sort((a, b) => b[0].length - a[0].length)[0];
    if (!padding || padding[0].length < 2) {
      return text;
    }

    const length = Math.max(1, padding[0].length + columns);
    const before = text.slice(0, padding.index);
    const after = text.slice(padding.index + padding[0].length);
    return `${before}${SEPARATOR.repeat(length)}${after}`;
  },

  /**
   * Remove the marker without leaving a double separator
   * @param {string} text - Status line
   * @returns {string} Line without the marker and one adjacent separator
   */
  removeMarker(text) {
    const adjacent = [`${SEPARATOR}${MARKER}`, `${MARKER}${SEPARATOR}`].find(
      (candidate) => text.includes(candidate),
    );
    return text.replace(adjacent || MARKER, '');
  },
};
