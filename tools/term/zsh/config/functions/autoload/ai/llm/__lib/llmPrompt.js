import * as anthropic from './adapters/anthropic/index.js';
import * as openai from './adapters/openai/index.js';
import { callModel } from './callModel.js';
import { loadConfig } from './loadConfig.js';
import { resolveModel } from './resolveModel.js';

export let __;

const ADAPTERS = { openai, anthropic };

/**
 * Send a prompt to a model and return its reply
 * @param {object} options - Options
 * @param {string} options.model - Identifier, like groq/openai/gpt-oss-120b
 * @param {string} [options.system] - System prompt
 * @param {string} options.prompt - User prompt
 * @returns {Promise<string>} The reply text
 */
export async function llmPrompt({ model, system, prompt }) {
  const config = await __.loadConfig();
  const resolved = resolveModel(config, model);
  const { provider, protocol } = resolved;

  const apiKey = __.getEnv(provider.apiKeyEnv);
  if (!apiKey) {
    throw new Error(`Missing API key, set ${provider.apiKeyEnv}`);
  }

  const adapter = ADAPTERS[protocol];
  const request = adapter.buildRequest({
    provider,
    model: resolved.model,
    apiKey,
    system,
    prompt,
  });
  const response = await __.callModel(request);
  return adapter.parseReply(response);
}

__ = {
  /**
   * Read an environment variable
   * @param {string} name - Variable name
   * @returns {string|undefined} Its value, if set
   */
  getEnv(name) {
    return process.env[name];
  },
  loadConfig,
  callModel,
};
