import { _ } from 'golgoth';

/**
 * Resolve a model name against the configuration
 * @param {object} config - Configuration, as read by loadConfig
 * @param {string} [name] - Global alias, provider/alias or provider/model. Defaults to config.default
 * @returns {{providerName: string, provider: object, protocol: string, model: string}} The provider, its protocol and the model
 */
export function resolveModel(config, name) {
  const requested = name || config.default;
  if (!requested) {
    throw new Error('Missing model, use --model provider/model');
  }

  // Global aliases come first, and point to a provider/model path
  const target = config.aliases?.[requested] ?? requested;

  // Model names can contain slashes, only the first one splits
  const separatorIndex = target.indexOf('/');
  if (separatorIndex === -1) {
    const aliases = _.keys(config.aliases);
    if (_.isEmpty(aliases)) {
      throw new Error(`Invalid model "${target}", expected provider/model`);
    }
    throw new Error(
      `Unknown alias "${target}", allowed: ${aliases.join(', ')}, or use provider/model`,
    );
  }
  const providerName = target.slice(0, separatorIndex);
  const nameInProvider = target.slice(separatorIndex + 1);

  const provider = config.providers[providerName];
  if (!provider) {
    const available = _.chain(config.providers).keys().join(', ').value();
    throw new Error(
      `Unknown provider "${providerName}", available: ${available}`,
    );
  }

  // Provider aliases come before the model list
  const model = provider.aliases?.[nameInProvider] ?? nameInProvider;
  if (!_.includes(provider.models, model)) {
    const allowed = [...provider.models, ..._.keys(provider.aliases)];
    throw new Error(
      `Unknown model "${nameInProvider}" for provider "${providerName}", allowed: ${allowed.join(', ')}`,
    );
  }

  return { providerName, provider, protocol: provider.protocol, model };
}
