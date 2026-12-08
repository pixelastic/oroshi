import { getApiAccess } from '@oroshi/api-shared/getApiAccess.js';

export let __;

/**
 * Read the configuration of CircleCI from getApiAccess
 * @returns {Promise<object>} The base URL and the key of the selected account
 */
export async function getConfig() {
  const { account } = __;

  // The account has its own route in the nono profile: circleci_<account>
  const service = account ? `circleci_${account}` : 'circleci';

  const { baseUrl, key } = await __.getApiAccess(service);
  return { baseUrl, key };
}

// The account that setAccount changes. Null is the default account
__ = {
  account: null,
  getApiAccess,
};
