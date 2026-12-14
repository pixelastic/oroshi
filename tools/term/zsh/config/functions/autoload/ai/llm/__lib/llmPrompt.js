import { getApiAccess } from '../../../api/__shared/__lib/getApiAccess.js';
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

  const access = provider.upstream
    ? { upstream: provider.upstream, secret: provider.secret }
    : provider.service;
  const { baseUrl, key } = await __.getApiAccess(access);

  const adapter = ADAPTERS[protocol];
  const request = adapter.buildRequest({
    provider,
    baseUrl,
    model: resolved.model,
    apiKey: key,
    system,
    prompt,
  });
  const response = await __.callModel(request);
  return adapter.parseReply(response);
}

__ = {
  getApiAccess,
  loadConfig,
  callModel,
};
