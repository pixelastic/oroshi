import { prompt, run } from 'firost';
import { callApi } from '../callApi.js';
import { connectionVerify } from './connectionVerify.js';

export let __;

/**
 * Authorize one Connection with its service: request the authorization link,
 * open it in the browser, wait for the user to confirm, then verify
 * @param {object} options - Connection to authorize
 * @param {number|string} options.id - Connection ID
 * @param {string[]} [options.scopes] - Scopes to ask, the default ones of Make when empty
 * @returns {Promise<boolean>} True when the service accepts the Connection
 */
export async function connectionAuthorize(options) {
  const { id, scopes = [] } = options;

  // The scopes go in the query, the API ignores them in the body
  const { url } = await __.callApi(`oauth/auth/${id}`, {
    method: 'POST',
    query: { scope: scopes },
  });
  await __.openBrowser(url);
  await __.waitForConfirmation();
  return await __.connectionVerify({ id });
}

__ = {
  /**
   * Open a url in the default browser
   * @param {string} url - Url to open
   * @returns {Promise} Resolves when the opener command ends
   */
  openBrowser(url) {
    return run(['xdg-open', url], { detached: true });
  },
  /**
   * Wait for the user to say that the authorization is done in the browser
   * @returns {Promise} Resolves when the user presses Enter
   */
  waitForConfirmation() {
    return prompt('Press Enter once you authorized the Connection');
  },
  callApi,
  connectionVerify,
};
