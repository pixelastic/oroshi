import { readSecret } from '@oroshi/api-shared/readSecret.js';

export let __;

const UPSTREAM = 'https://api.airtable.com';
const CONTENT_UPSTREAM = 'https://content.airtable.com';
const SECRET = 'AIRTABLE_TOKEN';

/**
 * Read the configuration of Airtable: the base URL and the key come from
 * the upstream and readSecret
 * @param {object} [options] - Options
 * @param {boolean} [options.content] - Use the content host, which serves the uploads
 * @returns {Promise<object>} The base URL and the key of the selected account
 */
export async function getConfig(options = {}) {
  const { content } = options;
  const { account } = __;

  // The account suffixes the secret: AIRTABLE_TOKEN_<ACCOUNT>. Both hosts
  // share it
  const suffix = account ? `_${account.toUpperCase()}` : '';

  const baseUrl = content ? CONTENT_UPSTREAM : UPSTREAM;
  const key = await __.readSecret(`${SECRET}${suffix}`);
  return { baseUrl, key };
}

// The account that setAccount changes. Null is the default account
__ = {
  account: null,
  readSecret,
};
