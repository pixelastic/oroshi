import { _ } from 'golgoth';
import { read } from 'firost';
import { parse } from 'jsonc-parser';
import { DEFAULT_CATALOG_PATH } from './catalogPath.js';

export let __;

/**
 * Read and validate the JSONC catalog of the models, as a flat list
 * @param {string} [filepath] - Path of the catalog file
 * @returns {Promise<object[]>} One entry per model: providerName, model, vendor, price, speed, quality, reliability (prompt null when the Catalog has none), hidden and fingerprint (undefined when the measures have none)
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
      vendor: model.vendor,
      price: model.price,
      speed: model.speed,
      quality: model.quality,
      reliability: __.readReliability(model),
      hidden: model.hidden,
      fingerprint: model.fingerprint,
    })),
  );
}

__ = {
  /**
   * Read the reliability of a model, which older Catalogs do not have
   * @param {object} model - Model entry
   * @returns {{prompt: number|null}} The reliability, with a null prompt when the entry has none
   */
  readReliability(model) {
    return model.reliability ?? { prompt: null };
  },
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
    const objects = [
      ['price', model.price],
      ['price.perMillionTokens', model.price?.perMillionTokens],
      ['speed', model.speed],
      ['quality', model.quality],
    ];
    const notObject = _.find(objects, ([, value]) => !_.isPlainObject(value));
    if (notObject) {
      return `${path}.${notObject[0]} must be an object`;
    }

    const isNonEmptyString = (value) => _.isString(value) && value !== '';
    const isNumber = (value) => _.isFinite(value);
    const isNumberOrNull = (value) => _.isNull(value) || _.isFinite(value);
    const isBoolean = (value) => _.isBoolean(value);
    const isFingerprintOrAbsent = (value) =>
      _.isUndefined(value) || /^[0-9a-f]{16}$/.test(value);
    const { perMillionTokens } = model.price;
    const checks = [
      ['vendor', model.vendor, isNonEmptyString, 'a non-empty string'],
      [
        'price.perMillionTokens.input',
        perMillionTokens.input,
        isNumber,
        'a number',
      ],
      [
        'price.perMillionTokens.output',
        perMillionTokens.output,
        isNumber,
        'a number',
      ],
      [
        'price.perMillionTokens.cachedInput',
        perMillionTokens.cachedInput,
        isNumberOrNull,
        'a number or null',
      ],
      ['price.prompt', model.price.prompt, isNumberOrNull, 'a number or null'],
      ['speed.prompt', model.speed.prompt, isNumberOrNull, 'a number or null'],
      [
        'quality.prompt',
        model.quality.prompt,
        isNumberOrNull,
        'a number or null',
      ],
      [
        'reliability.prompt',
        __.readReliability(model).prompt,
        isNumberOrNull,
        'a number or null',
      ],
      [
        'quality.commit',
        model.quality.commit,
        isNumberOrNull,
        'a number or null',
      ],
      ['hidden', model.hidden, isBoolean, 'a boolean'],
      [
        'fingerprint',
        model.fingerprint,
        isFingerprintOrAbsent,
        '16 hexadecimal characters',
      ],
    ];
    const failed = _.find(checks, ([, value, isValid]) => !isValid(value));
    return failed ? `${path}.${failed[0]} must be ${failed[3]}` : undefined;
  },
};
