import { _ } from 'golgoth';
import { callApi } from '../callApi.js';
import { connectionSearch } from './connectionSearch.js';
import { formatConnection } from './formatConnection.js';

export let __;

/**
 * Read one Connection of the Team, with its scopes
 * @param {object} options - ID of the Connection
 * @param {number|string} options.id - Connection ID
 * @returns {Promise<object>} The Connection, formatted, with its scopes (id and name)
 */
export async function connectionRead(options) {
  const id = Number(options.id);

  const response = await __.callApi(`connections/${id}`);

  // The endpoint gives no Scenario usage, so take it from the list
  const { results } = await __.connectionSearch({ limit: Infinity });
  const listed = _.find(results, { id });

  return {
    ...__.formatConnection(response.connection),
    scenarioIds: _.get(listed, 'scenarioIds', []),
    scopes: _.map(response.connection.scopes, (scope) =>
      _.pick(scope, ['id', 'name']),
    ),
  };
}

__ = {
  callApi,
  connectionSearch,
  formatConnection,
};
