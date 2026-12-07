import { _ } from 'golgoth';
import { resolveModel } from './resolveModel.js';

export let __;

// Vendor of the models that have no vendor prefix, from the start of their name
const VENDORS_BY_FAMILY = {
  claude: 'anthropic',
  gemma: 'google',
  gpt: 'openai',
};

/**
 * List every name that points to a model, with the model it resolves to
 * @param {object} config - Configuration, as read by loadConfig
 * @returns {Array<{alias: string, providerName: string, protocol: string, model: string, vendor: string}>} Global aliases first, then the aliases of each provider, providers sorted by name. A model without alias is named by its provider/model path
 */
export function listModels(config) {
  const globalNames = _.keys(config.aliases);
  const providerNames = _.chain(config.providers)
    .toPairs()
    .sortBy(0)
    .flatMap(([providerName, provider]) =>
      __.listProviderNames(provider, providerName),
    )
    .value();

  return _.map([...globalNames, ...providerNames], (name) => {
    const { providerName, protocol, model } = resolveModel(config, name);
    const vendor = __.findVendor(providerName, model);
    return { alias: name, providerName, protocol, model, vendor };
  });
}

__ = {
  /**
   * List the names of a provider: its aliases, then its models without alias
   * @param {object} provider - Provider configuration
   * @param {string} providerName - Provider name
   * @returns {string[]} Names, as provider/alias or provider/model
   */
  listProviderNames(provider, providerName) {
    const aliased = _.values(provider.aliases);
    const unaliased = _.difference(provider.knownModels ?? [], aliased);
    return _.map(
      [..._.keys(provider.aliases), ...unaliased],
      (name) => `${providerName}/${name}`,
    );
  },
  /**
   * Find who trained a model, whichever provider hosts it
   * @param {string} providerName - Provider hosting the model
   * @param {string} model - Model identifier
   * @returns {string} The vendor, or the provider when the model gives no hint
   */
  findVendor(providerName, model) {
    if (_.includes(model, '/')) {
      return _.chain(model).split('/').head().value();
    }
    const family = _.chain(model).split('-').head().value();
    return VENDORS_BY_FAMILY[family] ?? providerName;
  },
};
