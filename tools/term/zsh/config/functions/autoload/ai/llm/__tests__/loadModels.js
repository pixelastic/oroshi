import { remove, tmpDirectory, write } from 'firost';
import { loadModels } from '../__lib/loadModels.js';

describe('loadModels', () => {
  let testDirectory;
  beforeEach(() => {
    testDirectory = tmpDirectory('llm/loadModels');
  });
  afterEach(async () => {
    await remove(testDirectory);
  });

  const validModel = {
    price: { input: 1, output: 2, cachedInput: 0.5 },
    quality: 40,
    speed: 100,
    variant: 'Model A (Max)',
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

  it('keeps null quality and speed as null', async () => {
    const filepath = await writeCatalog({
      alpha: { 'model-a': { ...validModel, quality: null, speed: null } },
    });

    const actual = await loadModels(filepath);

    expect(actual).toEqual([
      {
        providerName: 'alpha',
        model: 'model-a',
        ...validModel,
        quality: null,
        speed: null,
      },
    ]);
  });

  it('accepts a model whose cachedInput is null', async () => {
    const price = { input: 1, output: 2, cachedInput: null };
    const filepath = await writeCatalog({
      alpha: { 'model-a': { ...validModel, price } },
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
      title: 'price missing',
      input: { alpha: { 'model-a': { ...validModel, price: undefined } } },
      expected: 'alpha.model-a.price must be an object',
    },
    {
      title: 'input price not a number',
      input: {
        alpha: {
          'model-a': {
            ...validModel,
            price: { ...validModel.price, input: '1' },
          },
        },
      },
      expected: 'alpha.model-a.price.input must be a number',
    },
    {
      title: 'output price missing',
      input: {
        alpha: {
          'model-a': {
            ...validModel,
            price: { ...validModel.price, output: undefined },
          },
        },
      },
      expected: 'alpha.model-a.price.output must be a number',
    },
    {
      title: 'cachedInput not a number or null',
      input: {
        alpha: {
          'model-a': {
            ...validModel,
            price: { ...validModel.price, cachedInput: 'free' },
          },
        },
      },
      expected: 'alpha.model-a.price.cachedInput must be a number or null',
    },
    {
      title: 'quality a string',
      input: { alpha: { 'model-a': { ...validModel, quality: 'high' } } },
      expected: 'alpha.model-a.quality must be a number or null',
    },
    {
      title: 'speed a string',
      input: { alpha: { 'model-a': { ...validModel, speed: 'fast' } } },
      expected: 'alpha.model-a.speed must be a number or null',
    },
    {
      title: 'variant a number',
      input: { alpha: { 'model-a': { ...validModel, variant: 3 } } },
      expected: 'alpha.model-a.variant must be a string or null',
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

  it('loads the shipped catalog, with 25 models', async () => {
    const actual = await loadModels();

    expect(actual).toHaveLength(25);
  });
});
