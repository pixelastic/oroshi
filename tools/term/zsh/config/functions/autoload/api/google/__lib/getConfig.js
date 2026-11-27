import { env, exists, firostError, readJson } from 'firost';
import { getClientCredentials } from './getClientCredentials.js';
import { loginCommand } from './loginCommand.js';
import { tokensPath } from './tokensPath.js';

export let __;

/**
 * Read the OAuth tokens and the OAuth client of Google
 * @returns {Promise<object>} The tokens of the selected account, the client id and secret, the default Drive folders of new Documents and Decks of that account, and the pandoc reference document
 */
export async function getConfig() {
  const { account } = __;

  // The client comes from the environment, the tokens from the file written by
  // google-login
  const { clientId, clientSecret } = getClientCredentials();
  const path = tokensPath(account);

  // Fail early when the user never logged in
  if (!(await exists(path))) {
    throw firostError('GOOGLE_LOGIN_REQUIRED', loginCommand(account));
  }

  const tokens = await readJson(path);

  // All are optional: a new Document or Deck lands at the root of the Drive
  // without a folder
  const docsFolderId = __.folderId('DOCS');
  const slidesFolderId = __.folderId('SLIDES');
  const referenceDoc = env('OROSHI_MD2GDOC_REFERENCE_DOC');

  return {
    tokens,
    clientId,
    clientSecret,
    docsFolderId,
    slidesFolderId,
    referenceDoc,
  };
}

__ = {
  // The account that setAccount changes. Null is the default account
  account: null,
  /**
   * Read the default Drive folder of the selected account. Named accounts read
   * the variable suffixed with their name (OROSHI_GOOGLE_DRIVE_DOCS_FOLDER_ID_PERSO)
   * @param {string} kind - DOCS or SLIDES
   * @returns {string} The folder id, empty when the variable is not set
   */
  folderId(kind) {
    const suffix = __.account ? `_${__.account.toUpperCase()}` : '';
    return env(`OROSHI_GOOGLE_DRIVE_${kind}_FOLDER_ID${suffix}`);
  },
};
