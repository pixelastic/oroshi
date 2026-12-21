import { _ } from 'golgoth';

/**
 * Extract the reply text from a chat completions response
 * @param {object} response - Parsed response body
 * @returns {string} The reply text
 */
export function parseReply(response) {
  const text = _.get(response, 'choices[0].message.content');
  if (!text) {
    const message = _.get(response, 'choices[0].message');
    const details = _.compact([
      _.has(response, 'choices[0].finish_reason') &&
        `finish_reason: ${response.choices[0].finish_reason}`,
      _.has(response, 'usage.completion_tokens') &&
        `completion_tokens: ${response.usage.completion_tokens}`,
      (message?.reasoning || message?.reasoning_content) && 'reasoning present',
    ]);
    const suffix = _.isEmpty(details) ? '' : ` (${details.join(', ')})`;
    throw new Error(`No text in the model reply${suffix}`);
  }
  return text;
}
