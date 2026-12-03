import { _ } from 'golgoth';
import { firostError } from 'firost';
import { callApi } from '../callApi.js';
import { connectionRead } from './connectionRead.js';

export let __;

/**
 * Delete one Connection of the Team, unless a Scenario uses it
 * @param {object} options - ID of the Connection
 * @param {number|string} options.id - Connection ID
 * @param {boolean} [options.force] - Delete it even when a Scenario uses it
 * @returns {Promise<number|string>} The ID of the removed Connection
 */
export async function connectionDelete(options) {
  const { id, force } = options;

  // The Scenarios stop working without their Connection, so a used Connection
  // is refused, unless forced
  const connection = await __.connectionRead({ id });
  if (!_.isEmpty(connection.scenarioIds) && !force) {
    throw firostError(
      'MAKE_CONNECTION_IN_USE',
      `Connection ${id} is used by Scenarios ${_.join(connection.scenarioIds, ', ')}`,
    );
  }

  // The API requires a confirmation only for a used Connection
  const query = force ? { confirmed: true } : undefined;
  await __.callApi(`connections/${id}`, { method: 'DELETE', query });
  return id;
}

__ = {
  callApi,
  connectionRead,
};
