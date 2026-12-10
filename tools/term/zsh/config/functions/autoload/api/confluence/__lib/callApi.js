import { firostError } from 'firost';
import { queryString } from '@oroshi/api-shared/queryString.js';
import { getConfig } from './getConfig.js';

export let __;

/**
 * Call the Confluence API, through the Atlassian gateway
 * @param {string} path - Path of the endpoint, from the v2 API
 * @param {object} [options] - Request options
 * @param {string} [options.apiPath] - Path of the API on the site, for an endpoint served by another API
 * @param {string} [options.method] - HTTP method
 * @param {object} [options.body] - Body of the request
 * @param {object} [options.query] - Query parameters, merged over the defaults
 * @param {object} [options.headers] - Headers, merged over the defaults
 * @returns {Promise<object|string>} The response of the API, or the empty body
 */
export async function callApi(path, options = {}) {
  const { method = 'GET', body, query, headers } = options;

  const { baseUrl, key, cloudId } = await __.getConfig();
  const { apiPath = 'wiki/api/v2' } = options;
  const gatewayUrl = `${baseUrl}/ex/confluence/${cloudId}/${apiPath}`;

  const search = queryString(query);
  const url = `${gatewayUrl}/${path}${search}`;

  // In the sandbox, the nono proxy only accepts Bearer from the client, and
  // injects the Basic header upstream
  const scheme = process.env.OROSHI_SANDBOX === '1' ? 'Bearer' : 'Basic';
  // A passed header replaces a default header, the authentication included
  const defaultHeaders = {
    // The key is the base64 of email:token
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
    throw firostError('CONFLUENCE_REQUEST_FAILED', error.message);
  }

  // Read the body as text, so that an empty body does not throw
  const text = await response.text();

  // The token is rejected
  if (response.status === 401) {
    throw firostError(
      'CONFLUENCE_REQUEST_FAILED',
      '401 Unauthorized, the CONFLUENCE_API_TOKEN token is expired or wrong',
    );
  }

  // The page does not exist, or the token cannot see it
  if (response.status === 404) {
    throw firostError(
      'CONFLUENCE_REQUEST_FAILED',
      '404 Page not found or restricted',
    );
  }

  if (!response.ok) {
    throw firostError(
      'CONFLUENCE_REQUEST_FAILED',
      `${response.status} ${text}`,
    );
  }

  // Return an empty body as it is, parse anything else
  if (!text) {
    return text;
  }
  try {
    return JSON.parse(text);
  } catch {
    throw firostError('CONFLUENCE_REQUEST_FAILED', text);
  }
}

__ = {
  fetch,
  getConfig,
};
