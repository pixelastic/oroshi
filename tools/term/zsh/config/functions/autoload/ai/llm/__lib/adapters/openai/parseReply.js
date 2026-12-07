import { _ } from 'golgoth';

/**
 * Extract the reply text from a chat completions response
 * @param {object} response - Parsed response body
 * @returns {string} The reply text
 */
export function parseReply(response) {
  const text = _.get(response, 'choices[0].message.content');
  if (!text) {
    throw new Error('No text in the model reply');
  }
  return text;
}
