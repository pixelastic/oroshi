import { _ } from 'golgoth';

/**
 * Tell if a Messages API response was cut off at the token limit
 * @param {object} response - Parsed response body
 * @returns {boolean} True when the stop reason is max_tokens
 */
export function isTruncated(response) {
  return _.get(response, 'stop_reason') === 'max_tokens';
}
