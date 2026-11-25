import { _, chalk } from 'golgoth';

export let __;

const COLORS = {
  input: 'cyan',
  output: 'green',
  cacheRead: 'yellow',
  cacheWrite: 'magenta',
};

/**
 * Render a usage summary as a colored table or as JSON
 * @param {object} summary - Scope and totals: scope, id, input, output,
 * cacheRead and cacheWrite
 * @param {string} mode - Output mode: "table" or "json"
 * @returns {string} The rendered text. The table follows the terminal color
 * support, the JSON never has colors
 */
export function renderUsage(summary, mode) {
  if (mode === 'json') {
    return JSON.stringify(summary);
  }
  return __.renderTable(summary);
}

__ = {
  /**
   * Render one aligned row per token type
   * @param {object} summary - Scope and totals
   * @returns {string} The table, one color per token type
   */
  renderTable(summary) {
    const types = _.keys(COLORS);
    const values = _.map(types, (type) =>
      summary[type].toLocaleString('en-US'),
    );
    const typeWidth = _.maxBy(types, 'length').length;
    const valueWidth = _.maxBy(values, 'length').length;

    return _.chain(types)
      .map((type, index) => {
        const label = type.padEnd(typeWidth);
        const value = values[index].padStart(valueWidth);
        return chalk[COLORS[type]](`${label}  ${value}`);
      })
      .join('\n')
      .value();
  },
};
