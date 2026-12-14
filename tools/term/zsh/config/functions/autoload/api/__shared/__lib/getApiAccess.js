import path from 'node:path';
import { _ } from 'golgoth';
import { firostError, readJson, run } from 'firost';

export let __;

// The nono profile is the single source of the routes: upstream URL, and the
// secret name through the command that captures it
const PROFILE_RELATIVE_PATH =
  'private/tools/term/sandbox/config/profiles/dist/profile.json';

/**
 * Get the base URL and the key to call a service, in the sandbox or outside it
 * Given an upstream and a secret, the base URL is the upstream and the key is
 * read with secret-read, in both modes. In the sandbox, secret-read returns a
 * phantom that the nono proxy redeems
 * Given a service, in the sandbox the base URL is the local nono proxy and the
 * key a placeholder. Outside it, the base URL is the upstream and the key is
 * read with secret-read
 * @param {string|object} access - Name of the route in the nono profile, such
 * as make, or { upstream, secret }
 * @returns {Promise<object>} { baseUrl, key }
 */
export async function getApiAccess(access) {
  if (_.isPlainObject(access)) {
    return {
      baseUrl: access.upstream,
      key: await __.readSecret(access.secret),
    };
  }
  const service = access;
  if (process.env.OROSHI_SANDBOX === '1') {
    return __.getSandboxAccess(service);
  }
  return await __.getLocalAccess(service);
}

__ = {
  /**
   * Read the nono profile
   * @returns {Promise<object>} The parsed profile
   */
  readProfile() {
    return readJson(
      path.resolve(process.env.OROSHI_ROOT, PROFILE_RELATIVE_PATH),
    );
  },
  /**
   * Read the proxy URL and the placeholder key that nono sets for a route
   * @param {string} service - Name of the route
   * @returns {object} { baseUrl, key }
   */
  getSandboxAccess(service) {
    // nono derives the variable names from the route name
    const prefix = service.toUpperCase();
    const variables = {
      baseUrl: `${prefix}_BASE_URL`,
      key: `${prefix}_API_KEY`,
    };

    return _.mapValues(variables, (variable) => {
      const value = process.env[variable];
      if (!value) {
        throw firostError('API_ACCESS_SANDBOX_INCOMPLETE', `Set ${variable}`);
      }
      return value;
    });
  },
  /**
   * Read the upstream URL from the nono profile, and the key with secret-read
   * @param {string} service - Name of the route
   * @returns {Promise<object>} { baseUrl, key }
   */
  async getLocalAccess(service) {
    const profile = await __.readProfile();
    const route = _.get(profile, ['network', 'custom_credentials', service]);
    if (!route) {
      throw firostError(
        'API_ACCESS_UNKNOWN_SERVICE',
        `No route for ${service} in the nono profile`,
      );
    }

    const secretName = __.getSecretName(profile, service);
    return {
      baseUrl: route.upstream,
      key: await __.readSecret(secretName),
    };
  },
  /**
   * Find the secret name in the command that captures the key of a route
   * @param {object} profile - The nono profile
   * @param {string} service - Name of the route
   * @returns {string} Name of the secret
   */
  getSecretName(profile, service) {
    const command = _.get(profile, ['credential_capture', service, 'command']);
    const isSecretRead = path.basename(_.get(command, 0, '')) === 'secret-read';
    const secretName = isSecretRead ? command[1] : null;
    if (!secretName) {
      throw firostError(
        'API_ACCESS_SECRET_MISSING',
        `The nono profile has no secret-read capture for ${service}`,
      );
    }
    return secretName;
  },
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
