import { _ } from 'golgoth';
import { MAX_TOKENS } from '../../maxTokens.js';

/**
 * Build a chat completions request for an OpenAI-compatible provider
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
  const messages = _.compact([
    system ? { role: 'system', content: system } : null,
    { role: 'user', content: prompt },
  ]);

  return {
    url: `${baseUrl}/${provider.apiPath}/chat/completions`,
    headers: {
      Authorization: `Bearer ${apiKey}`,
      'Content-Type': 'application/json',
    },
    body: { model, messages, max_tokens: MAX_TOKENS },
  };
}
