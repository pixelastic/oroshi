import { readSecret } from '../../../api/__shared/__lib/readSecret.js';
import * as anthropic from './adapters/anthropic/index.js';
import * as openai from './adapters/openai/index.js';
import { callModel } from './callModel.js';
import { computeCost } from './computeCost.js';
import { loadConfig } from './loadConfig.js';
import { loadModels } from './loadModels.js';
import { resolveModel } from './resolveModel.js';

export let __;

const ADAPTERS = { openai, anthropic };

export const TRUNCATED_MESSAGE =
  'The model reply was cut off at the token limit';

/**
 * Send a prompt to a model and return its reply
 * @param {object} options - Options
 * @param {string} options.model - Identifier, like groq/openai/gpt-oss-120b
 * @param {string} [options.system] - System prompt
 * @param {string} options.prompt - User prompt
 * @returns {Promise<string>} The reply text. Throws when the reply was cut off at the token limit
 */
export async function llmPrompt({ model, system, prompt }) {
  const { text, truncated } = await llmPromptWithStats({
    model,
    system,
    prompt,
  });
  if (truncated) {
    throw new Error(TRUNCATED_MESSAGE);
  }
  return text;
}

/**
 * Send a prompt to a model and return its reply, with stats about the call
 * @param {object} options - Options
 * @param {string} options.model - Identifier, like groq/openai/gpt-oss-120b
 * @param {string} [options.system] - System prompt
 * @param {string} options.prompt - User prompt
 * @returns {Promise<{text: string, truncated: boolean, stats: object}>} The reply text, whether it was cut off at the token limit, and the stats: model, durationMs, inputTokens, outputTokens, cost. A cut-off reply has an empty text
 */
export async function llmPromptWithStats({ model, system, prompt }) {
  const config = await __.loadConfig();
  const resolved = resolveModel(config, model);
  const { provider, protocol } = resolved;

  const baseUrl = provider.upstream;
  const key = await __.readSecret(provider.secret);

  const adapter = ADAPTERS[protocol];
  const request = adapter.buildRequest({
    provider,
    baseUrl,
    model: resolved.model,
    apiKey: key,
    system,
    prompt,
  });
  const start = performance.now();
  const response = await __.callModel(request);
  const durationMs = performance.now() - start;

  const truncated = adapter.isTruncated(response);
  const text = truncated ? '' : adapter.parseReply(response);
  const { inputTokens, outputTokens } = adapter.parseUsage(response);
  const price = await __.findPrice(resolved);
  const cost = computeCost({ inputTokens, outputTokens, price });
  return {
    text,
    truncated,
    stats: {
      model: `${resolved.providerName}/${resolved.model}`,
      durationMs,
      inputTokens,
      outputTokens,
      cost,
    },
  };
}

__ = {
  /**
   * Find the catalog price of a resolved model
   * @param {{providerName: string, model: string}} resolved - Resolved model
   * @returns {Promise<object|undefined>} The price, if the catalog lists the model
   */
  async findPrice({ providerName, model }) {
    try {
      const models = await loadModels();
      return models.find(
        (m) => m.providerName === providerName && m.model === model,
      )?.price;
    } catch {
      return undefined;
    }
  },
  readSecret,
  loadConfig,
  callModel,
};
