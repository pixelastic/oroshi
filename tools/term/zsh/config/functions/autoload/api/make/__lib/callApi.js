import { firostError } from 'firost';
import { queryString } from '@oroshi/api-shared/queryString.js';
import { getConfig } from './getConfig.js';

export let __;

/**
 * Call the Make API
 * @param {string} path - Path of the endpoint
 * @param {object} [options] - Request options
 * @param {string} [options.baseUrl] - Base URL of the endpoint, the Make API of the route by default
 * @param {string} [options.method] - HTTP method
 * @param {object} [options.body] - Body of the request
 * @param {object} [options.query] - Query parameters, merged over the defaults
 * @param {object} [options.headers] - Headers, merged over the defaults
 * @returns {Promise<object|string>} The response of the API, or the empty body
 */
export async function callApi(path, options = {}) {
  const { baseUrl, method = 'GET', body, query, headers } = options;

  const { key, baseUrl: accessUrl } = await __.getConfig();
  const root = baseUrl || `${accessUrl}/api/v2`;

  // A passed query key replaces a default key
  const defaultQuery = {};
  const search = queryString({ ...defaultQuery, ...query });
  const url = `${root}/${path}${search}`;

  // A passed header replaces a default header, the authentication included.
  // Make expects Token, not Bearer. In the sandbox, the nono proxy only accepts
  // Bearer from the client, and injects the Token header upstream
  const scheme = process.env.OROSHI_SANDBOX === '1' ? 'Bearer' : 'Token';
  const defaultHeaders = {
    Authorization: `${scheme} ${key}`,
    'Content-Type': 'application/json',
  };

  let response;
  try {
    response = await __.fetch(url, {
      method,
      headers: { ...defaultHeaders, ...headers },
      body: body && JSON.stringify(body),
    });
  } catch (error) {
    throw firostError('MAKE_REQUEST_FAILED', error.message);
  }

  // Read the body as text, so that an empty body does not throw
  const text = await response.text();

  if (!response.ok) {
    throw firostError('MAKE_REQUEST_FAILED', `${response.status} ${text}`);
  }

  // Return an empty body as it is, parse anything else
  if (!text) {
    return text;
  }
  try {
    return JSON.parse(text);
  } catch {
    throw firostError('MAKE_REQUEST_FAILED', text);
  }
}

__ = {
  fetch,
  getConfig,
};
