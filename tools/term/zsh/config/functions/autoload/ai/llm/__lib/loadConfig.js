import { fileURLToPath } from 'node:url';
import { _ } from 'golgoth';
import { read } from 'firost';
import { parse } from 'jsonc-parser';

export let __;

const DEFAULT_CONFIG_PATH = fileURLToPath(
  new URL('../llm.jsonc', import.meta.url),
);
const PROTOCOLS = ['openai', 'anthropic'];

/**
 * Read and validate the JSONC configuration of the llm commands
 * @param {string} [filepath] - Path of the configuration file
 * @returns {Promise<object>} The configuration
 */
export async function loadConfig(filepath = DEFAULT_CONFIG_PATH) {
  const content = await read(filepath);

  const syntaxErrors = [];
  const config = parse(content, syntaxErrors, { allowTrailingComma: true });
  const problem = !_.isEmpty(syntaxErrors)
    ? 'invalid JSONC syntax'
    : __.findProblem(config);
  if (problem) {
    throw new Error(`Invalid configuration (${filepath}): ${problem}`);
  }

  return config;
}

__ = {
  /**
   * Find the first thing wrong in a parsed configuration
   * @param {object} config - Parsed configuration
   * @returns {string|undefined} Description of the problem, if any
   */
  findProblem(config) {
    if (!_.isPlainObject(config?.providers)) {
      return 'providers must be an object';
    }

    return _.chain(config.providers)
      .map((provider, name) => __.findProviderProblem(provider, name))
      .compact()
      .first()
      .value();
  },
  /**
   * Find the first thing wrong in a provider
   * @param {object} provider - Provider configuration
   * @param {string} name - Provider name
   * @returns {string|undefined} Description of the problem, if any
   */
  findProviderProblem(provider, name) {
    const path = `providers.${name}`;
    const isFilled = (value) => _.isString(value) && value !== '';

    if (!isFilled(provider?.upstream)) {
      return `${path}.upstream must be a non-empty string`;
    }
    if (!isFilled(provider.secret)) {
      return `${path}.secret must be a non-empty string`;
    }
    if (!isFilled(provider.apiPath)) {
      return `${path}.apiPath must be a non-empty string`;
    }
    if (!_.includes(PROTOCOLS, provider.protocol)) {
      return `${path}.protocol must be one of: ${PROTOCOLS.join(', ')}`;
    }
    const hasValidKnownModels =
      provider.knownModels === undefined ||
      (_.isArray(provider.knownModels) &&
        _.every(provider.knownModels, _.isString));
    if (!hasValidKnownModels) {
      return `${path}.knownModels must be a list of strings`;
    }
    return undefined;
  },
};
