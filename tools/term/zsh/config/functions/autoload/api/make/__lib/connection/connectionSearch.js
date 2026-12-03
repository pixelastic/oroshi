import { _ } from 'golgoth';
import { callApi } from '../callApi.js';
import { defaultLimit } from '../defaultLimit.js';
import { getConfig } from '../getConfig.js';
import { pageSizes } from '../pageSizes.js';
import { paginate } from '../paginate.js';
import { formatConnection } from './formatConnection.js';

export let __;

/**
 * Search the Connections of the Team by name, and tell if more exist
 * @param {object} [options] - Search options
 * @param {string} [options.query] - Text to look for in the names, all Connections by default
 * @param {number} [options.limit] - Maximum number of Connections
 * @returns {Promise<object>} The results (the Connections, formatted) and hasMore, true when more Connections exist than the limit
 */
export async function connectionSearch(options = {}) {
  const { query, limit = defaultLimit } = options;

  const { teamId } = await __.getConfig();
  const { items, hasMore } = await paginate(
    async () => {
      // The API ignores the pagination and the name filter of this endpoint:
      // one request returns every Connection, so the filter is done here
      const response = await __.callApi('connections', { query: { teamId } });
      return _.filter(
        response.connections,
        (connection) =>
          String(connection.teamId) === String(teamId) &&
          __.matchesName(connection, query),
      );
    },
    { limit, pageSize: pageSizes.connection },
  );

  return { results: _.map(items, __.formatConnection), hasMore };
}

__ = {
  /**
   * Tell if the name of a Connection contains the text, ignoring the case
   * @param {object} connection - Connection, as returned by the API
   * @param {string} [query] - Text to look for, everything matches without it
   * @returns {boolean} True when the name matches
   */
  matchesName(connection, query) {
    if (!query) {
      return true;
    }
    return _.chain(connection.name)
      .toLower()
      .includes(_.toLower(query))
      .value();
  },
  callApi,
  getConfig,
  formatConnection,
};
