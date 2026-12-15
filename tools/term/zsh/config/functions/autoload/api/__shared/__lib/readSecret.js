import { firostError, run } from 'firost';

export let __;

/**
 * Read a secret with secret-read, in the sandbox or outside it
 * In the sandbox, secret-read returns a phantom that the nono proxy redeems
 * @param {string} secretName - Name of the secret that holds the key
 * @returns {Promise<string>} The value of the secret
 */
export async function readSecret(secretName) {
  try {
    const result = await __.run(['secret-read', secretName], {
      stdout: false,
    });
    return result.stdout;
  } catch (error) {
    throw firostError('API_ACCESS_SECRET_FAILED', error.message);
  }
}

__ = {
  run,
};
