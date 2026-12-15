import { _ } from 'golgoth';

const API_VERSION = '2026-10-21';
// The Messages API requires max_tokens, and llm-prompt has no flag for it
const DEFAULT_MAX_TOKENS = 4096;

/**
 * Build a Messages API request for Anthropic
 * @param {object} options - Options
 * @param {object} options.provider - Provider configuration
 * @param {string} options.baseUrl - Base URL of the service, the upstream of the provider
 * @param {string} options.model - Model identifier, as the provider knows it
 * @param {string} options.apiKey - API key of the provider
 * @param {string} [options.system] - System prompt
 * @param {string} options.prompt - User prompt
 * @returns {{url: string, headers: object, body: object}} The request
 */
export function buildRequest({
  provider,
  baseUrl,
  model,
  apiKey,
  system,
  prompt,
}) {
  return {
    url: `${baseUrl}/${provider.apiPath}/messages`,
    headers: {
      'x-api-key': apiKey,
      'anthropic-version': API_VERSION,
      'content-type': 'application/json',
    },
    body: _.omitBy(
      {
        model,
        max_tokens: DEFAULT_MAX_TOKENS,
        system,
        messages: [{ role: 'user', content: prompt }],
      },
      (value) => value === undefined || value === '',
    ),
  };
}
