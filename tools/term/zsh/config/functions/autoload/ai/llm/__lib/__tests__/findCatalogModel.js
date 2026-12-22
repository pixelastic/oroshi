import { remove, tmpDirectory, write } from 'firost';
import { findCatalogModel } from '../findCatalogModel.js';

describe('findCatalogModel', () => {
  let testDirectory;
  let catalogPath;
  const entry = {
    vendor: 'acme-labs',
    price: {
      perMillionTokens: { input: 1, output: 4, cachedInput: null },
      prompt: null,
    },
    speed: { prompt: null },
    quality: { prompt: null, commit: null },
    hidden: false,
  };
  beforeEach(async () => {
    testDirectory = tmpDirectory('findCatalogModel');
    catalogPath = `${testDirectory}/models.jsonc`;
    const catalog = { together: { 'openai/gpt-oss-120b': entry } };
    await write(JSON.stringify(catalog), catalogPath);
  });
  afterEach(async () => {
    await remove(testDirectory);
  });

  it('finds a Model whose name contains slashes', async () => {
    const actual = await findCatalogModel({
      path: 'together/openai/gpt-oss-120b',
      catalogPath,
    });

    expect(actual).toHaveProperty('providerName', 'together');
    expect(actual).toHaveProperty('model', 'openai/gpt-oss-120b');
  });

  it.each([
    {
      title: 'a Model of the Catalog without its Provider',
      path: 'openai/gpt-oss-120b',
    },
    { title: 'an unknown Model', path: 'together/unknown' },
    { title: 'a path with no slash', path: 'small' },
  ])('throws on $title', async ({ path }) => {
    let actual = null;
    try {
      await findCatalogModel({ path, catalogPath });
    } catch (error) {
      actual = error;
    }

    expect(actual).toHaveProperty(
      'message',
      `Unknown model ${path}, it is not in the Catalog. List the Models with llm-model-list --all`,
    );
  });
});
