import { fileURLToPath } from 'node:url';
import { _ } from 'golgoth';
import { read } from 'firost';
import { parse } from 'jsonc-parser';

export let __;

const DEFAULT_CATALOG_PATH = fileURLToPath(
  new URL('../__data/models.jsonc', import.meta.url),
);

/**
 * Read and validate the JSONC catalog of the models, as a flat list
 * @param {string} [filepath] - Path of the catalog file
 * @returns {Promise<object[]>} One entry per model: providerName, model, price, quality, speed, variant
 */
export async function loadModels(filepath = DEFAULT_CATALOG_PATH) {
  const content = await read(filepath);

  const syntaxErrors = [];
  const catalog = parse(content, syntaxErrors, { allowTrailingComma: true });
  const problem = !_.isEmpty(syntaxErrors)
    ? 'invalid JSONC syntax'
    : __.findProblem(catalog);
  if (problem) {
    throw new Error(`Invalid catalog (${filepath}): ${problem}`);
  }

  return _.flatMap(catalog, (models, providerName) =>
    _.map(models, (model, name) => ({
      providerName,
      model: name,
      price: model.price,
      quality: model.quality,
      speed: model.speed,
      variant: model.variant,
    })),
  );
}

__ = {
  /**
   * Find the first thing wrong in a parsed catalog
   * @param {object} catalog - Parsed catalog
   * @returns {string|undefined} Description of the problem, if any
   */
  findProblem(catalog) {
    if (!_.isPlainObject(catalog)) {
      return 'catalog must be an object';
    }

    return _.chain(catalog)
      .map((models, providerName) =>
        __.findProviderProblem(models, providerName),
      )
      .compact()
      .first()
      .value();
  },
  /**
   * Find the first thing wrong in the models of a provider
   * @param {object} models - Models of the provider
   * @param {string} providerName - Provider name
   * @returns {string|undefined} Description of the problem, if any
   */
  findProviderProblem(models, providerName) {
    if (!_.isPlainObject(models)) {
      return `${providerName} must be an object`;
    }

    return _.chain(models)
      .map((model, name) =>
        __.findModelProblem(model, `${providerName}.${name}`),
      )
      .compact()
      .first()
      .value();
  },
  /**
   * Find the first thing wrong in a model
   * @param {object} model - Model entry
   * @param {string} path - Dotted path of the model, used to name the faulty key
   * @returns {string|undefined} Description of the problem, if any
   */
  findModelProblem(model, path) {
    if (!_.isPlainObject(model)) {
      return `${path} must be an object`;
    }
    if (!_.isPlainObject(model.price)) {
      return `${path}.price must be an object`;
    }

    const isNumber = (value) => _.isFinite(value);
    const isNumberOrNull = (value) => _.isNull(value) || _.isFinite(value);
    const isStringOrNull = (value) => _.isNull(value) || _.isString(value);
    const checks = [
      [`${path}.price.input`, model.price.input, isNumber, 'a number'],
      [`${path}.price.output`, model.price.output, isNumber, 'a number'],
      [
        `${path}.price.cachedInput`,
        model.price.cachedInput,
        isNumberOrNull,
        'a number or null',
      ],
      [`${path}.quality`, model.quality, isNumberOrNull, 'a number or null'],
      [`${path}.speed`, model.speed, isNumberOrNull, 'a number or null'],
      [`${path}.variant`, model.variant, isStringOrNull, 'a string or null'],
    ];
    const failed = _.find(checks, ([, value, isValid]) => !isValid(value));
    return failed ? `${failed[0]} must be ${failed[3]}` : undefined;
  },
};
