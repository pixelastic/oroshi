import { _ } from 'golgoth';

export let __;

const ERROR_LABELS = {
  401: 'Authentication failed',
  403: 'Access denied',
  429: 'Rate limit reached',
};

/**
 * Send a request to a model provider
 * @param {object} request - Request, as built by an adapter
 * @param {string} request.url - Endpoint
 * @param {object} request.headers - HTTP headers
 * @param {object} request.body - JSON body
 * @returns {Promise<object>} Parsed JSON reply of the provider
 */
export async function callModel({ url, headers, body }) {
  let response;
  try {
    response = await __.fetch(url, {
      method: 'POST',
      headers,
      body: JSON.stringify(body),
    });
  } catch (error) {
    const detail = __.causeDetail(error.cause);
    throw new Error(
      `Network error: ${error.message}${detail ? ` (${detail})` : ''}`,
      { cause: error },
    );
  }

  const text = await response.text();
  if (!response.ok) {
    throw new Error(__.errorMessage(response.status, text));
  }
  return JSON.parse(text);
}

__ = {
  /**
   * Describe the low-level cause of a failed fetch, like its code and message
   * @param {Error|undefined} cause - The cause attached to the fetch error
   * @returns {string} The description, empty if there is no cause
   */
  causeDetail(cause) {
    return _.chain([cause?.code, cause?.message]).compact().join(': ').value();
  },
  /**
   * Build a one-line error message from a failed HTTP response
   * @param {number} status - HTTP status
   * @param {string} text - Raw body of the response
   * @returns {string} The message
   */
  errorMessage(status, text) {
    const label = ERROR_LABELS[status] ?? 'Provider error';
    const detail = __.errorDetail(text);
    return `${label} (HTTP ${status})${detail ? `: ${detail}` : ''}`;
  },
  /**
   * Read the error message the provider put in its body
   * @param {string} text - Raw body of the response
   * @returns {string|undefined} The message, if the body has one
   */
  errorDetail(text) {
    try {
      return _.get(JSON.parse(text), 'error.message');
    } catch {
      return undefined;
    }
  },
  fetch,
};
