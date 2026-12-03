import { _ } from 'golgoth';
import { rawColumn } from '@oroshi/api-shared/rawColumn.js';
import { connectionSearch } from './connectionSearch.js';

export let __;

/**
 * List the Connections of the Team as raw lines, one per Connection
 * @param {object} options - Same options as search
 * @returns {Promise<string>} Raw lines, joined with a newline
 */
export async function connectionListRaw(options) {
  // Ask search for the Connections, with the flags we received
  const { results, hasMore } = await __.connectionSearch(options);
  if (hasMore) {
    console.error('More results exist, raise --limit');
  }

  return _.chain(results)
    .map((connection) => __.toLine(connection))
    .join('\n')
    .value();
}

__ = {
  /**
   * Turn one Connection into a raw line
   * @param {object} connection - Connection, as returned by search
   * @returns {string} The id, name, service label, expiration, Scenario IDs and theme, separated by ▮
   */
  toLine(connection) {
    const { id, name, accountLabel, expire, scenarioIds, theme } = connection;
    return _.chain([id, name, accountLabel, expire, scenarioIds, theme])
      .map((value) => rawColumn(value))
      .join('▮')
      .value();
  },
  connectionSearch,
};
