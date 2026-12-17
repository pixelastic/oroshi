import { _ } from 'golgoth';

/**
 * Extract the token counts from a Messages API response
 * @param {object} response - Parsed response body
 * @returns {{inputTokens: number|null, outputTokens: number|null}} Token counts, null when missing
 */
export function parseUsage(response) {
  return {
    inputTokens: _.get(response, 'usage.input_tokens', null),
    outputTokens: _.get(response, 'usage.output_tokens', null),
  };
}
