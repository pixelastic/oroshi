import { _ } from 'golgoth';

/**
 * Tell if a chat completions response was cut off at the token limit
 * @param {object} response - Parsed response body
 * @returns {boolean} True when the finish reason is length
 */
export function isTruncated(response) {
  return _.get(response, 'choices[0].finish_reason') === 'length';
}
