import { _ } from 'golgoth';

export let __;

/**
 * Attribute the tokens of tool results to the tool that was called
 * @param {object[]} entries - Calls ({ toolUseId, name }) and results
 * ({ toolUseId, tokens }), in any order. Repeated ids count once, as resumed
 * sessions copy earlier history
 * @returns {object[]} One row per tool: name, calls and estimatedTokens,
 * biggest first. Results without a call go under "unknown"
 */
export function attributeTools(entries) {
  const names = __.indexBy(entries, 'name');
  const tokens = __.indexBy(entries, 'tokens');

  return _.chain(_.union(_.keys(names), _.keys(tokens)))
    .groupBy((id) => names[id] ?? 'unknown')
    .map((ids, name) => ({
      name,
      calls: ids.length,
      estimatedTokens: _.sumBy(ids, (id) => tokens[id] ?? 0),
    }))
    .orderBy('estimatedTokens', 'desc')
    .value();
}

__ = {
  /**
   * Index a field of the entries by tool_use_id, first one wins
   * @param {object[]} entries - Calls and results
   * @param {string} field - Field to index
   * @returns {object} Value of the field, by tool_use_id
   */
  indexBy(entries, field) {
    return _.chain(entries)
      .filter((entry) => _.has(entry, field))
      .uniqBy('toolUseId')
      .keyBy('toolUseId')
      .mapValues(field)
      .value();
  },
};
