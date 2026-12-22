import { read, remove, tmpDirectory, write } from 'firost';
import { loadModels } from '../loadModels.js';
import { updateCommitQuality } from '../updateCommitQuality.js';

describe('updateCommitQuality', () => {
  let testDirectory;
  let filepath;
  const entry = ({ price = 0.01, speed = 30, quality = 50, hidden }) => ({
    vendor: 'acme-labs',
    price: {
      perMillionTokens: { input: 1, output: 4, cachedInput: null },
      prompt: price,
    },
    speed: { prompt: speed },
    quality: { prompt: quality, commit: null },
    hidden,
  });
  beforeEach(async () => {
    testDirectory = tmpDirectory('updateCommitQuality');
    filepath = `${testDirectory}/models.jsonc`;
    // good-model beats bad-model on every axis, but the Catalog still says
    // that bad-model is visible: only recomputing hidden would change it
    const catalog = {
      groq: {
        'good-model': entry({ hidden: false }),
        'bad-model': entry({
          price: 0.05,
          speed: 10,
          quality: 20,
          hidden: false,
        }),
      },
    };
    const json = JSON.stringify(catalog, null, 2).replace(
      '"bad-model"',
      '// Slow and costly\n    "bad-model"',
    );
    await write(`// Header of the catalog\n${json}\n`, filepath);
  });
  afterEach(async () => {
    await remove(testDirectory);
  });

  const find = async (model) => {
    const models = await loadModels(filepath);
    return models.find((m) => m.model === model);
  };
  const run = (options = {}) =>
    updateCommitQuality({
      providerName: 'groq',
      model: 'good-model',
      score: 0.4,
      filepath,
      ...options,
    });

  it('writes the score in quality.commit of the Model', async () => {
    await run();

    expect(await find('good-model')).toHaveProperty('quality.commit', 0.4);
  });

  it('changes nothing else, hidden included', async () => {
    const before = await loadModels(filepath);

    await run();

    const after = await loadModels(filepath);
    before[0].quality.commit = 0.4;
    expect(after).toEqual(before);
    expect(await find('bad-model')).toHaveProperty('hidden', false);
  });

  it('keeps the comments of the file', async () => {
    await run();

    const actual = await read(filepath);
    expect(actual).toContain('// Header of the catalog');
    expect(actual).toContain('// Slow and costly');
  });

  it('throws on a Model that the Catalog does not list, and leaves the file as is', async () => {
    const before = await read(filepath);

    let actual = null;
    try {
      await run({ model: 'unknown-model' });
    } catch (error) {
      actual = error;
    }

    expect(actual).toHaveProperty(
      'message',
      'Unknown model groq/unknown-model, it is not in the Catalog',
    );
    expect(await read(filepath)).toEqual(before);
  });
});
