import { _ } from 'golgoth';

/**
 * Resolve a provider/model identifier against the configuration
 * @param {object} config - Configuration, as read by loadConfig
 * @param {string} [identifier] - Identifier, like groq/openai/gpt-oss-120b
 * @returns {{providerName: string, provider: object, protocol: string, model: string}} The provider, its protocol and the model
 */
export function resolveModel(config, identifier) {
  if (!identifier) {
    throw new Error('Missing model, use --model provider/model');
  }

  // Model names can contain slashes, only the first one splits
  const separatorIndex = identifier.indexOf('/');
  if (separatorIndex === -1) {
    throw new Error(`Invalid model "${identifier}", expected provider/model`);
  }
  const providerName = identifier.slice(0, separatorIndex);
  const model = identifier.slice(separatorIndex + 1);

  const provider = config.providers[providerName];
  if (!provider) {
    const available = _.chain(config.providers).keys().join(', ').value();
    throw new Error(
      `Unknown provider "${providerName}", available: ${available}`,
    );
  }

  if (!_.includes(provider.models, model)) {
    const allowed = provider.models.join(', ');
    throw new Error(
      `Unknown model "${model}" for provider "${providerName}", allowed: ${allowed}`,
    );
  }

  return { providerName, provider, protocol: provider.protocol, model };
}
