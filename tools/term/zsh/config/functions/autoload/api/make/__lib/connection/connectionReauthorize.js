import { firostError } from 'firost';
import { connectionAuthorize } from './connectionAuthorize.js';
import { connectionRead } from './connectionRead.js';

export let __;

/**
 * Authorize an existing OAuth Connection again. It keeps its ID, so the
 * Scenarios stay attached
 * @param {object} options - Connection to authorize
 * @param {number|string} options.id - Connection ID
 * @param {string[]} [options.scopes] - Scopes to ask
 * @returns {Promise<object>} The verified Connection
 */
export async function connectionReauthorize(options) {
  const { id, scopes } = options;

  // Only an OAuth Connection has a browser flow to run again
  const connection = await __.connectionRead({ id });
  if (connection.accountType !== 'oauth') {
    throw firostError(
      'MAKE_CONNECTION_NOT_OAUTH',
      `Connection ${id} is not an OAuth Connection. Update it in the Make interface`,
    );
  }

  const verified = await __.connectionAuthorize({ id, scopes });
  if (!verified) {
    throw firostError(
      'MAKE_CONNECTION_NOT_VERIFIED',
      `Connection ${id} was not verified after the authorization`,
    );
  }

  return await __.connectionRead({ id });
}

__ = {
  connectionAuthorize,
  connectionRead,
};
