import { firostError } from 'firost';
import { getApiAccess } from '@oroshi/api-shared/getApiAccess.js';

export let __;

/**
 * Read the configuration of Make: the base URL and the key come from
 * getApiAccess, the team ID from the environment
 * @returns {Promise<object>} The base URL, the key and the team ID of the selected account
 */
export async function getConfig() {
  const { account } = __;

  // The account has its own route in the nono profile (make_<account>), and
  // suffixes the team ID variable: MAKE_DOT_COM_TEAM_ID_<ACCOUNT>
  const service = account ? `make_${account}` : 'make';
  const suffix = account ? `_${account.toUpperCase()}` : '';
  const teamIdVariable = `MAKE_DOT_COM_TEAM_ID${suffix}`;

  // Fail early when the team ID is empty, and name it
  const teamId = process.env[teamIdVariable];
  if (!teamId) {
    throw firostError('MAKE_CREDENTIALS_MISSING', `Set ${teamIdVariable}`);
  }

  const { baseUrl, key } = await __.getApiAccess(service);
  return { baseUrl, key, teamId };
}

// The account that setAccount changes. Null is the default account
__ = {
  account: null,
  getApiAccess,
};
