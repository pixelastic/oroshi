import { _ } from 'golgoth';
import { resolveModel } from './resolveModel.js';

export let __;

/**
 * List every name that points to a model, with the model it resolves to
 * @param {object} config - Configuration, as read by loadConfig
 * @param {object[]} catalog - Catalog entries, as read by loadModels
 * @param {object} [options] - Options
 * @param {boolean} [options.all] - Also list the models flagged hidden in the catalog
 * @param {string} [options.fingerprint] - Current fingerprint of the benchmark, as computed by computeBenchmarkFingerprint
 * @returns {Array<{alias: string, providerName: string, protocol: string, model: string, vendor: string, price: object|null, speed: object|null, quality: object|null, reliability: object|null, hidden: boolean, stale: boolean}>} Global aliases first, then the aliases of each provider, providers sorted by name. A model without alias is named by its provider/model path. A model absent from the catalog gets its provider as vendor, null price, speed, quality and reliability, and is not hidden. A row is stale when the fingerprint of its catalog entry is absent or differs from the current one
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
    const entry = _.find(catalog, { providerName, model });
    return {
      alias: name,
      providerName,
      protocol,
      model,
      vendor: entry?.vendor ?? providerName,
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
};
