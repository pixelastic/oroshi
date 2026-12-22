import { _ } from 'golgoth';
import { resolveModel } from './resolveModel.js';

export let __;

// Company behind the organization that prefixes a model name, when they differ
const VENDORS_BY_ORGANIZATION = {
  qwen: 'alibaba',
  'deepseek-ai': 'deepseek',
  minimaxai: 'minimax',
  'meta-models': 'meta',
  moonshotai: 'moonshot',
  'stepfun-ai': 'stepfun',
  'zai-org': 'zai',
};

// Vendor of the models that have no vendor prefix, from the start of their name
const VENDORS_BY_FAMILY = {
  claude: 'anthropic',
  gemma: 'google',
  gpt: 'openai',
};

/**
 * List every name that points to a model, with the model it resolves to
 * @param {object} config - Configuration, as read by loadConfig
 * @param {object[]} catalog - Catalog entries, as read by loadModels
 * @param {object} [options] - Options
 * @param {boolean} [options.all] - Also list the models flagged hidden in the catalog
 * @param {string} [options.fingerprint] - Current fingerprint of the benchmark, as computed by computeBenchmarkFingerprint
 * @returns {Array<{alias: string, providerName: string, protocol: string, model: string, vendor: string, price: object|null, speed: object|null, quality: object|null, reliability: object|null, hidden: boolean, stale: boolean}>} Global aliases first, then the aliases of each provider, providers sorted by name. A model without alias is named by its provider/model path. A model absent from the catalog gets null price, speed, quality and reliability, and is not hidden. A row is stale when the fingerprint of its catalog entry is absent or differs from the current one
 */
export function listModels(config, catalog, { all = false, fingerprint } = {}) {
  const globalNames = _.keys(config.aliases);
  const providerNames = _.chain(config.providers)
    .toPairs()
    .sortBy(0)
    .flatMap(([providerName, provider]) =>
      __.listProviderNames(provider, providerName, catalog),
    )
    .value();

  const rows = _.map([...globalNames, ...providerNames], (name) => {
    const { providerName, protocol, model } = resolveModel(config, name);
    const vendor = __.findVendor(providerName, model);
    const entry = _.find(catalog, { providerName, model });
    return {
      alias: name,
      providerName,
      protocol,
      model,
      vendor,
      price: entry?.price ?? null,
      speed: entry?.speed ?? null,
      quality: entry?.quality ?? null,
      reliability: entry?.reliability ?? null,
      hidden: entry?.hidden ?? false,
      stale: !entry?.fingerprint || entry.fingerprint !== fingerprint,
    };
  });
  return all ? rows : _.reject(rows, 'hidden');
}

__ = {
  /**
   * List the names of a provider: its aliases, then its catalog models without alias
   * @param {object} provider - Provider configuration
   * @param {string} providerName - Provider name
   * @param {object[]} catalog - Catalog entries, as read by loadModels
   * @returns {string[]} Names, as provider/alias or provider/model
   */
  listProviderNames(provider, providerName, catalog) {
    const aliased = _.values(provider.aliases);
    const unaliased = _.chain(catalog)
      .filter({ providerName })
      .map('model')
      .difference(aliased)
      .value();
    return _.map(
      [..._.keys(provider.aliases), ...unaliased],
      (name) => `${providerName}/${name}`,
    );
  },
  /**
   * Find who trained a model, whichever provider hosts it
   * @param {string} providerName - Provider hosting the model
   * @param {string} model - Model identifier
   * @returns {string} The company that trained it, or the provider when the model gives no hint
   */
  findVendor(providerName, model) {
    if (_.includes(model, '/')) {
      const organization = _.chain(model).split('/').head().toLower().value();
      return VENDORS_BY_ORGANIZATION[organization] ?? organization;
    }
    const family = _.chain(model).split('-').head().value();
    return VENDORS_BY_FAMILY[family] ?? providerName;
  },
};
