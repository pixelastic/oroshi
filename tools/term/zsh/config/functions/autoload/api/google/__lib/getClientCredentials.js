import { absolute, env, exists, firostError, readJson } from 'firost';

/**
 * Read the OAuth client of the Google app from the vault
 * @returns {Promise<{clientId: string, clientSecret: string}>} The client id and secret
 */
export async function getClientCredentials() {
  const path = absolute(env('OROSHI_FOLDER_VAULT'), 'google', 'client.json');

  // Fail early when the file or one of its keys is missing
  const missing = firostError(
    'GOOGLE_CREDENTIALS_MISSING',
    `Create ${path} with client_id and client_secret`,
  );
  if (!(await exists(path))) {
    throw missing;
  }

  const { client_id: clientId, client_secret: clientSecret } =
    await readJson(path);
  if (!clientId || !clientSecret) {
    throw missing;
  }

  return { clientId, clientSecret };
}
