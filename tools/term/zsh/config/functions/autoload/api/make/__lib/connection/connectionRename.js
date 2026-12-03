import { callApi } from '../callApi.js';
import { formatConnection } from './formatConnection.js';

export let __;

/**
 * Rename one Connection. The other fields keep their value
 * @param {object} options - ID of the Connection, and its new name
 * @param {number|string} options.id - Connection ID
 * @param {string} options.name - New name of the Connection
 * @returns {Promise<object>} The renamed Connection, formatted
 */
export async function connectionRename(options) {
  const { id, name } = options;

  // PATCH changes only the name, so no credential passes through here
  const response = await __.callApi(`connections/${id}`, {
    method: 'PATCH',
    body: { name },
  });
  return __.formatConnection(response.connection);
}

__ = {
  callApi,
  formatConnection,
};
