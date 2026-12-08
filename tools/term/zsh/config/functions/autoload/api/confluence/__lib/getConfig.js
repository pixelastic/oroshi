import { _ } from 'golgoth';
import { firostError } from 'firost';
import { getApiAccess } from '@oroshi/api-shared/getApiAccess.js';

export let __;

/**
 * Read the configuration of Confluence: the base URL and the key come from
 * getApiAccess, the site from the environment
 * @returns {Promise<object>} The base URL, the key, the cloud id and the domain of the selected account
 */
export async function getConfig() {
  const { account } = __;

  // The account has its own route in the nono profile: confluence_<account>
  const service = account ? `confluence_${account}` : 'confluence';

  // The account selects the variables: CONFLUENCE_CLOUD_ID_<ACCOUNT>
  const suffix = account ? `_${account.toUpperCase()}` : '';
  const variables = {
    cloudId: `CONFLUENCE_CLOUD_ID${suffix}`,
    domain: `CONFLUENCE_DOMAIN${suffix}`,
  };

  const site = _.mapValues(variables, (variable) => {
    // Fail early when a variable is empty
    if (!process.env[variable]) {
      throw firostError('CONFLUENCE_CREDENTIALS_MISSING', `Set ${variable}`);
    }
    return process.env[variable];
  });

  const { baseUrl, key } = await __.getApiAccess(service);
  return { baseUrl, key, ...site };
}

// The account that setAccount changes. Null is the default account
__ = {
  account: null,
  getApiAccess,
};
