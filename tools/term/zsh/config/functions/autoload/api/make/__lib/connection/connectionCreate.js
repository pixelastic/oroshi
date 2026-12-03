import { _ } from 'golgoth';
import { firostError } from 'firost';
import { callApi } from '../callApi.js';
import { getConfig } from '../getConfig.js';
import { connectionAuthorize } from './connectionAuthorize.js';
import { connectionDelete } from './connectionDelete.js';
import { connectionRead } from './connectionRead.js';

export let __;

/**
 * Create one OAuth Connection in the Team, and authorize it. It is deleted
 * again when the authorization fails, so no orphan stays in the Team
 * @param {object} options - Content of the Connection
 * @param {string} options.name - Name of the Connection
 * @param {string} options.service - Service of the Connection, as the accountName of Make (airtable3)
 * @param {string[]} [options.scopes] - Scopes to ask
 * @returns {Promise<object>} The verified Connection
 */
export async function connectionCreate(options) {
  const { name, service, scopes } = options;

  const { teamId } = await __.getConfig();

  // The API asks a tokenType for a service without OAuth, which this command
  // cannot give
  let response;
  try {
    response = await __.callApi('connections', {
      method: 'POST',
      query: { teamId: Number(teamId) },
      body: { accountName: name, accountType: service },
    });
  } catch (error) {
    if (!_.includes(error.message, 'tokenType')) {
      throw error;
    }
    throw firostError(
      'MAKE_CONNECTION_NOT_OAUTH',
      `Service ${service} has no OAuth. Create its Connection in the Make interface`,
    );
  }
  const { id } = response.connection;

  let verified;
  try {
    verified = await __.connectionAuthorize({ id, scopes });
  } catch (error) {
    await __.connectionDelete({ id });
    throw error;
  }
  if (!verified) {
    await __.connectionDelete({ id });
    throw firostError(
      'MAKE_CONNECTION_NOT_VERIFIED',
      `Connection of ${service} was not verified, and has been deleted`,
    );
  }

  return await __.connectionRead({ id });
}

__ = {
  callApi,
  connectionAuthorize,
  connectionDelete,
  connectionRead,
  getConfig,
};
