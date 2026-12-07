import { _ } from 'golgoth';

/**
 * Extract the reply text from a Messages API response
 * @param {object} response - Parsed response body
 * @returns {string} The reply text
 */
export function parseReply(response) {
  if (response?.type === 'error') {
    const detail = _.get(response, 'error.message');
    throw new Error(`Provider error${detail ? `: ${detail}` : ''}`);
  }

  const text = _.chain(response)
    .get('content')
    .filter({ type: 'text' })
    .map('text')
    .join('')
    .value();
  if (!text) {
    throw new Error('No text in the model reply');
  }
  return text;
}
