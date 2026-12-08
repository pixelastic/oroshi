import { getApiAccess } from '@oroshi/api-shared/getApiAccess.js';

export let __;

/**
 * Read the configuration of Notion: the base URL and the key come from
 * getApiAccess
 * @returns {Promise<object>} The base URL and the key of the selected account
 */
export async function getConfig() {
  const { account } = __;

  // The account has its own route in the nono profile: notion_<account>
  const service = account ? `notion_${account}` : 'notion';

  const { baseUrl, key } = await __.getApiAccess(service);
  return { baseUrl, key };
}

// The account that setAccount changes. Null is the default account
__ = {
  account: null,
  getApiAccess,
};
