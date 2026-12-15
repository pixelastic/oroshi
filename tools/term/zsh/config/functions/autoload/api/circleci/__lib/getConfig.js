import { readSecret } from '@oroshi/api-shared/readSecret.js';

export let __;

const UPSTREAM = 'https://circleci.com';
const SECRET = 'CIRCLECI_TOKEN';

/**
 * Read the configuration of CircleCI: the key comes from readSecret
 * @returns {Promise<object>} The base URL and the key of the selected account
 */
export async function getConfig() {
  const { account } = __;

  // The account suffixes the secret: CIRCLECI_TOKEN_<ACCOUNT>
  const suffix = account ? `_${account.toUpperCase()}` : '';

  const baseUrl = UPSTREAM;
  const key = await __.readSecret(`${SECRET}${suffix}`);
  return { baseUrl, key };
}

// The account that setAccount changes. Null is the default account
__ = {
  account: null,
  readSecret,
};
