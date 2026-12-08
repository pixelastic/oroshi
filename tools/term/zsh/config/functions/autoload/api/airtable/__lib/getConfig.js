import { getApiAccess } from '@oroshi/api-shared/getApiAccess.js';

export let __;

/**
 * Read the configuration of Airtable: the base URL and the key come from
 * getApiAccess
 * @param {object} [options] - Options
 * @param {boolean} [options.content] - Use the content host, which serves the uploads
 * @returns {Promise<object>} The base URL and the key of the selected account
 */
export async function getConfig(options = {}) {
  const { content } = options;
  const { account } = __;

  // The account and the host select the route in the nono profile:
  // airtable[_<account>][_content]
  const service = ['airtable', account, content && 'content']
    .filter(Boolean)
    .join('_');

  const { baseUrl, key } = await __.getApiAccess(service);
  return { baseUrl, key };
}

// The account that setAccount changes. Null is the default account
__ = {
  account: null,
  getApiAccess,
};
