import { firostError } from 'firost';
import { getApiAccess } from '@oroshi/api-shared/getApiAccess.js';

export let __;

const UPSTREAM = 'https://eu2.make.com';
const SECRET = 'MAKE_DOT_COM_API_KEY';

/**
 * Read the configuration of Make: the base URL and the key come from
 * getApiAccess, the team ID from the environment
 * @returns {Promise<object>} The base URL, the key and the team ID of the selected account
 */
export async function getConfig() {
  const { account } = __;

  // The account suffixes the secret (MAKE_DOT_COM_API_KEY_<ACCOUNT>) and
  // the team ID variable (MAKE_DOT_COM_TEAM_ID_<ACCOUNT>)
  const suffix = account ? `_${account.toUpperCase()}` : '';
  const teamIdVariable = `MAKE_DOT_COM_TEAM_ID${suffix}`;

  // Fail early when the team ID is empty, and name it
  const teamId = process.env[teamIdVariable];
  if (!teamId) {
    throw firostError('MAKE_CREDENTIALS_MISSING', `Set ${teamIdVariable}`);
  }

  const { baseUrl, key } = await __.getApiAccess({
    upstream: UPSTREAM,
    secret: `${SECRET}${suffix}`,
  });
  return { baseUrl, key, teamId };
}

// The account that setAccount changes. Null is the default account
__ = {
  account: null,
  getApiAccess,
};
