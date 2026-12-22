import { _ } from 'golgoth';
import { remove, tmpDirectory, write } from 'firost';
import { loadModels } from '../loadModels.js';

describe('loadModels', () => {
  let testDirectory;
  beforeEach(() => {
    testDirectory = tmpDirectory('llm/loadModels');
  });
  afterEach(async () => {
    await remove(testDirectory);
  });

  const validModel = {
    vendor: 'acme-labs',
    price: {
      perMillionTokens: { input: 1, output: 2, cachedInput: 0.5 },
      prompt: 0.002,
    },
    speed: { prompt: 100 },
    quality: { prompt: 40, commit: 0.8 },
    reliability: { prompt: 0.9 },
    hidden: false,
  };

  /**
   * Write a JSONC catalog file in the test directory
   * @param {string|object} content - Raw content, or an object to stringify
   * @returns {Promise<string>} Path of the file
   */
  async function writeCatalog(content) {
    const filepath = `${testDirectory}/models.jsonc`;
    await write(
      typeof content === 'string' ? content : JSON.stringify(content),
      filepath,
    );
    return filepath;
  }

  /**
   * Build a model of the catalog, with some fields overridden
   * @param {object} overrides - Top level fields to replace
   * @returns {object} Model entry
   */
  function modelWith(overrides) {
    return { ...validModel, ...overrides };
  }

  it('returns one entry per model, with its provider name', async () => {
    const filepath = await writeCatalog(`{
      // Comments are allowed
      "alpha": { "model-a": ${JSON.stringify(validModel)} },
      "beta": {
        "model-b": ${JSON.stringify(validModel)},
        "model-c": ${JSON.stringify(validModel)},
      },
    }`);

    const actual = await loadModels(filepath);

    expect(actual).toEqual([
      { providerName: 'alpha', model: 'model-a', ...validModel },
      { providerName: 'beta', model: 'model-b', ...validModel },
      { providerName: 'beta', model: 'model-c', ...validModel },
    ]);
  });

  it('exposes the vendor of an entry', async () => {
    const filepath = await writeCatalog({
      alpha: { 'model-a': modelWith({ vendor: 'zeta' }) },
    });

    const actual = await loadModels(filepath);

    expect(actual).toHaveProperty('0.vendor', 'zeta');
  });

  it('reads the static prices from price.perMillionTokens', async () => {
    const filepath = await writeCatalog({ alpha: { 'model-a': validModel } });

    const actual = await loadModels(filepath);

    expect(actual).toHaveProperty('0.price.perMillionTokens', {
      input: 1,
      output: 2,
      cachedInput: 0.5,
    });
  });

  it('keeps a null measure as null', async () => {
    const nullModel = {
      vendor: 'acme-labs',
      price: { ...validModel.price, prompt: null },
      speed: { prompt: null },
      quality: { prompt: null, commit: null },
      reliability: { prompt: null },
      hidden: false,
    };
    const filepath = await writeCatalog({ alpha: { 'model-a': nullModel } });

    const actual = await loadModels(filepath);

    expect(actual).toEqual([
      { providerName: 'alpha', model: 'model-a', ...nullModel },
    ]);
  });

  it('loads a null reliability for a Model without the field', async () => {
    const withoutReliability = _.omit(validModel, 'reliability');
    const filepath = await writeCatalog({
      alpha: { 'model-a': withoutReliability },
    });

    const actual = await loadModels(filepath);

    expect(actual).toHaveProperty('0.reliability', { prompt: null });
  });

  it('reads the fingerprint of the measures, and leaves it undefined when absent', async () => {
    const filepath = await writeCatalog({
      alpha: {
        'model-a': modelWith({ fingerprint: '0123456789abcdef' }),
        'model-b': validModel,
      },
    });

    const actual = await loadModels(filepath);

    expect(actual[0]).toHaveProperty('fingerprint', '0123456789abcdef');
    expect(actual[1].fingerprint).toBeUndefined();
  });

  it('accepts a model whose cachedInput is null', async () => {
    const price = {
      perMillionTokens: { input: 1, output: 2, cachedInput: null },
      prompt: null,
    };
    const filepath = await writeCatalog({
      alpha: { 'model-a': modelWith({ price }) },
    });

    const actual = await loadModels(filepath);

    expect(actual).toHaveProperty('0.price', price);
  });

  it.each([
    {
      title: 'syntax error',
      input: '{ "alpha": ',
      expected: 'invalid JSONC syntax',
    },
    {
      title: 'top level not an object',
      input: [],
      expected: 'catalog must be an object',
    },
    {
      title: 'provider not an object',
      input: { alpha: 'nope' },
      expected: 'alpha must be an object',
    },
    {
      title: 'model not an object',
      input: { alpha: { 'model-a': 42 } },
      expected: 'alpha.model-a must be an object',
    },
    {
      title: 'vendor missing',
      input: { alpha: { 'model-a': modelWith({ vendor: undefined }) } },
      expected: 'alpha.model-a.vendor must be a non-empty string',
    },
    {
      title: 'vendor empty',
      input: { alpha: { 'model-a': modelWith({ vendor: '' }) } },
      expected: 'alpha.model-a.vendor must be a non-empty string',
    },
    {
      title: 'vendor not a string',
      input: { alpha: { 'model-a': modelWith({ vendor: 42 }) } },
      expected: 'alpha.model-a.vendor must be a non-empty string',
    },
    {
      title: 'price missing',
      input: { alpha: { 'model-a': modelWith({ price: undefined }) } },
      expected: 'alpha.model-a.price must be an object',
    },
    {
      title: 'perMillionTokens missing',
      input: {
        alpha: {
          'model-a': modelWith({
            price: { ...validModel.price, perMillionTokens: undefined },
          }),
        },
      },
      expected: 'alpha.model-a.price.perMillionTokens must be an object',
    },
    {
      title: 'input price not a number',
      input: {
        alpha: {
          'model-a': modelWith({
            price: {
              ...validModel.price,
              perMillionTokens: {
                ...validModel.price.perMillionTokens,
                input: '1',
              },
            },
          }),
        },
      },
      expected: 'alpha.model-a.price.perMillionTokens.input must be a number',
    },
    {
      title: 'output price missing',
      input: {
        alpha: {
          'model-a': modelWith({
            price: {
              ...validModel.price,
              perMillionTokens: {
                ...validModel.price.perMillionTokens,
                output: undefined,
              },
            },
          }),
        },
      },
      expected: 'alpha.model-a.price.perMillionTokens.output must be a number',
    },
    {
      title: 'cachedInput not a number or null',
      input: {
        alpha: {
          'model-a': modelWith({
            price: {
              ...validModel.price,
              perMillionTokens: {
                ...validModel.price.perMillionTokens,
                cachedInput: 'free',
              },
            },
          }),
        },
      },
      expected:
        'alpha.model-a.price.perMillionTokens.cachedInput must be a number or null',
    },
    {
      title: 'price.prompt a string',
      input: {
        alpha: {
          'model-a': modelWith({
            price: { ...validModel.price, prompt: 'cheap' },
          }),
        },
      },
      expected: 'alpha.model-a.price.prompt must be a number or null',
    },
    {
      title: 'speed missing',
      input: { alpha: { 'model-a': modelWith({ speed: undefined }) } },
      expected: 'alpha.model-a.speed must be an object',
    },
    {
      title: 'speed.prompt a string',
      input: { alpha: { 'model-a': modelWith({ speed: { prompt: 'fast' } }) } },
      expected: 'alpha.model-a.speed.prompt must be a number or null',
    },
    {
      title: 'quality missing',
      input: { alpha: { 'model-a': modelWith({ quality: undefined }) } },
      expected: 'alpha.model-a.quality must be an object',
    },
    {
      title: 'quality.prompt a string',
      input: {
        alpha: {
          'model-a': modelWith({
            quality: { ...validModel.quality, prompt: 'high' },
          }),
        },
      },
      expected: 'alpha.model-a.quality.prompt must be a number or null',
    },
    {
      title: 'quality.commit a string',
      input: {
        alpha: {
          'model-a': modelWith({
            quality: { ...validModel.quality, commit: 'high' },
          }),
        },
      },
      expected: 'alpha.model-a.quality.commit must be a number or null',
    },
    {
      title: 'reliability.prompt a string',
      input: {
        alpha: {
          'model-a': modelWith({ reliability: { prompt: 'high' } }),
        },
      },
      expected: 'alpha.model-a.reliability.prompt must be a number or null',
    },
    {
      title: 'fingerprint not a string',
      input: { alpha: { 'model-a': modelWith({ fingerprint: 42 }) } },
      expected: 'alpha.model-a.fingerprint must be 16 hexadecimal characters',
    },
    {
      title: 'fingerprint malformed',
      input: { alpha: { 'model-a': modelWith({ fingerprint: 'not-a-hash' }) } },
      expected: 'alpha.model-a.fingerprint must be 16 hexadecimal characters',
    },
    {
      title: 'hidden not a boolean',
      input: { alpha: { 'model-a': modelWith({ hidden: 'no' }) } },
      expected: 'alpha.model-a.hidden must be a boolean',
    },
  ])('throws on $title, naming the problem', async ({ input, expected }) => {
    const filepath = await writeCatalog(input);

    let actual = null;
    try {
      await loadModels(filepath);
    } catch (error) {
      actual = error;
    }

    expect(actual).toHaveProperty(
      'message',
      `Invalid catalog (${filepath}): ${expected}`,
    );
  });

  it('loads the shipped catalog, with 26 models', async () => {
    const actual = await loadModels();

    expect(actual).toHaveLength(26);
  });
});
