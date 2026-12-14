import { firostError, run } from 'firost';

export let __;

/**
 * Get the base URL and the key to call a service, in the sandbox or outside it
 * The base URL is the upstream and the key is read with secret-read, in both
 * modes. In the sandbox, secret-read returns a phantom that the nono proxy
 * redeems
 * @param {object} access - { upstream, secret }
 * @param {string} access.upstream - Base URL of the service
 * @param {string} access.secret - Name of the secret that holds the key
 * @returns {Promise<object>} { baseUrl, key }
 */
export async function getApiAccess(access) {
  return {
    baseUrl: access.upstream,
    key: await __.readSecret(access.secret),
  };
}

__ = {
  /**
   * Read a secret with secret-read
   * @param {string} secretName - Name of the secret
   * @returns {Promise<string>} The decrypted value
   */
  async readSecret(secretName) {
    try {
      const result = await __.run(['secret-read', secretName], {
        stdout: false,
      });
      return result.stdout;
    } catch (error) {
      throw firostError('API_ACCESS_SECRET_FAILED', error.message);
    }
  },
  run,
};
