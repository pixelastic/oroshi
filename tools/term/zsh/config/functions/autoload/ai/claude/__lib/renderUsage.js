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
 * cacheRead and cacheWrite, and optionally the tools rows
 * @param {string} mode - Output mode: "table" or "json"
 * @returns {string} The rendered text. The table follows the terminal color
 * support, the JSON never has colors
 */
export function renderUsage(summary, mode) {
  if (mode === 'json') {
    return JSON.stringify(summary);
  }
  const table = __.renderTable(summary);
  if (!summary.tools) {
    return table;
  }
  return `${table}\n\n${__.renderTools(summary.tools)}`;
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

  /**
   * Render the tools section, labeled as an estimate
   * @param {object[]} tools - Rows: name, calls and estimatedTokens
   * @returns {string} A header, then one aligned row per tool
   */
  renderTools(tools) {
    const names = _.map(tools, 'name');
    const calls = _.map(tools, (tool) => tool.calls.toLocaleString('en-US'));
    const tokens = _.map(tools, (tool) =>
      tool.estimatedTokens.toLocaleString('en-US'),
    );
    const [nameWidth, callsWidth, tokensWidth] = _.map(
      [names, calls, tokens],
      (column) => _.chain(column).map('length').max().value() ?? 0,
    );

    const rows = _.map(names, (name, index) =>
      [
        name.padEnd(nameWidth),
        calls[index].padStart(callsWidth),
        tokens[index].padStart(tokensWidth),
      ].join('  '),
    );
    return ['tools (estimated tokens)', ...rows].join('\n');
  },
};
