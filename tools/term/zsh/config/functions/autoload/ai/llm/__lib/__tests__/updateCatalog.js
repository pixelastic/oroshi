import { read, remove, tmpDirectory, write } from 'firost';
import { loadModels } from '../loadModels.js';
import { updateCatalog } from '../updateCatalog.js';

describe('updateCatalog', () => {
  const fingerprint = '0123456789abcdef';
  const measures = { quality: 90, reliability: 0.8, speed: 20, cost: 0.001 };
  let testDirectory;
  let filepath;
  const entry = ({
    price = null,
    speed = null,
    quality = null,
    reliability = null,
    hidden,
    fingerprint: entryFingerprint,
  }) => ({
    vendor: 'acme-labs',
    price: {
      perMillionTokens: { input: 1, output: 4, cachedInput: null },
      prompt: price,
    },
    speed: { prompt: speed },
    quality: { prompt: quality, commit: 12 },
    reliability: { prompt: reliability },
    hidden,
    fingerprint: entryFingerprint,
  });
  beforeEach(async () => {
    testDirectory = tmpDirectory('updateCatalog');
    filepath = `${testDirectory}/models.jsonc`;
    // The file starts with a commented header, and a comment above new-model
    const catalog = {
      groq: {
        'new-model': entry({ hidden: false }),
        'good-model': entry({
          price: 0.01,
          speed: 10,
          quality: 50,
          reliability: 1,
          hidden: false,
          fingerprint,
        }),
        'bad-model': entry({
          price: 0.05,
          speed: 40,
          quality: 20,
          reliability: 0.5,
          hidden: false,
          fingerprint,
        }),
      },
      together: {
        'stale-model': entry({ hidden: true }),
        'old-model': entry({
          price: 0.5,
          speed: 90,
          quality: 1,
          hidden: true,
          fingerprint: 'fedcba9876543210',
        }),
      },
    };
    const json = JSON.stringify(catalog, null, 2).replace(
      '"new-model"',
      '// Not benchmarked yet\n    "new-model"',
    );
    await write(`// Header of the catalog\n${json}\n`, filepath);
  });
  afterEach(async () => {
    await remove(testDirectory);
  });

  const find = async (providerName, model) => {
    const models = await loadModels(filepath);
    return models.find(
      (m) => m.providerName === providerName && m.model === model,
    );
  };

  it('writes the four measures in the entry of the Model', async () => {
    await updateCatalog({
      providerName: 'groq',
      model: 'new-model',
      measures,
      fingerprint,
      filepath,
    });

    const actual = await find('groq', 'new-model');
    expect(actual).toHaveProperty('price.prompt', 0.001);
    expect(actual).toHaveProperty('speed.prompt', 20);
    expect(actual).toHaveProperty('quality.prompt', 90);
    expect(actual).toHaveProperty('reliability.prompt', 0.8);
  });

  it('writes the fingerprint of the benchmark in the entry of the Model', async () => {
    await updateCatalog({
      providerName: 'groq',
      model: 'new-model',
      measures,
      fingerprint,
      filepath,
    });

    const actual = await find('groq', 'new-model');
    expect(actual).toHaveProperty('fingerprint', fingerprint);
    const other = await find('together', 'old-model');
    expect(other).toHaveProperty('fingerprint', 'fedcba9876543210');
  });

  it('leaves the reliability of a Model measured with another fingerprint stale', async () => {
    await updateCatalog({
      providerName: 'groq',
      model: 'new-model',
      measures,
      fingerprint,
      filepath,
    });

    const actual = await find('together', 'old-model');
    expect(actual).toHaveProperty('reliability.prompt', null);
    expect(actual).toHaveProperty('fingerprint', 'fedcba9876543210');
    expect(actual.fingerprint).not.toEqual(fingerprint);
  });

  it('never touches the static price, the commit quality or the other Models', async () => {
    await updateCatalog({
      providerName: 'groq',
      model: 'new-model',
      measures,
      fingerprint,
      filepath,
    });

    const actual = await find('groq', 'new-model');
    expect(actual).toHaveProperty('price.perMillionTokens', {
      input: 1,
      output: 4,
      cachedInput: null,
    });
    expect(actual).toHaveProperty('quality.commit', 12);
    const other = await find('groq', 'good-model');
    expect(other).toHaveProperty('quality.prompt', 50);
  });

  it('writes a null measure as null', async () => {
    await updateCatalog({
      providerName: 'groq',
      model: 'good-model',
      measures: { quality: 0, reliability: 0, speed: null, cost: null },
      fingerprint,
      filepath,
    });

    const actual = await find('groq', 'good-model');
    expect(actual).toHaveProperty('price.prompt', null);
    expect(actual).toHaveProperty('speed.prompt', null);
    expect(actual).toHaveProperty('quality.prompt', 0);
    expect(actual).toHaveProperty('reliability.prompt', 0);
  });

  it('recomputes hidden for the Models measured with the current fingerprint', async () => {
    await updateCatalog({
      providerName: 'groq',
      model: 'new-model',
      measures,
      fingerprint,
      filepath,
    });

    expect(await find('groq', 'bad-model')).toHaveProperty('hidden', true);
    expect(await find('groq', 'good-model')).toHaveProperty('hidden', false);
  });

  it('keeps the hidden flag of the Models that are not measured or stale', async () => {
    await updateCatalog({
      providerName: 'groq',
      model: 'new-model',
      measures,
      fingerprint,
      filepath,
    });

    expect(await find('together', 'stale-model')).toHaveProperty(
      'hidden',
      true,
    );
    expect(await find('together', 'old-model')).toHaveProperty('hidden', true);
  });

  it('does not reveal a hidden Model when the benchmark is for another Model', async () => {
    await updateCatalog({
      providerName: 'groq',
      model: 'new-model',
      measures: { quality: 0, reliability: 0, speed: null, cost: null },
      fingerprint,
      filepath,
    });

    expect(await find('together', 'old-model')).toHaveProperty('hidden', true);
  });

  it('keeps the comments of the file', async () => {
    await updateCatalog({
      providerName: 'groq',
      model: 'new-model',
      measures,
      fingerprint,
      filepath,
    });

    const actual = await read(filepath);
    expect(actual).toContain('// Header of the catalog');
    expect(actual).toContain('// Not benchmarked yet');
  });

  it('throws on a Model that the Catalog does not list, and leaves the file as is', async () => {
    const before = await read(filepath);

    let actual = null;
    try {
      await updateCatalog({
        providerName: 'groq',
        model: 'missing',
        measures,
        fingerprint,
        filepath,
      });
    } catch (error) {
      actual = error;
    }

    expect(actual).toHaveProperty(
      'message',
      'Unknown model groq/missing, it is not in the Catalog',
    );
    expect(await read(filepath)).toEqual(before);
  });
});
