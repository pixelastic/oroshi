import { _ } from 'golgoth';
import { listModels } from '../listModels.js';

describe('listModels', () => {
  const config = {
    default: 'medium',
    aliases: {
      small: 'groq/gpt-oss-20b',
      large: 'anthropic/sonnet',
    },
    providers: {
      groq: {
        protocol: 'openai',
        aliases: { 'gpt-oss-20b': 'openai/gpt-oss-20b' },
      },
      anthropic: {
        protocol: 'anthropic',
        aliases: { haiku: 'claude-haiku-5-5', sonnet: 'claude-sonnet-5-5' },
      },
    },
  };
  /**
   * Build a catalog entry in the new schema
   * @param {string} providerName - Provider name
   * @param {string} model - Model identifier
   * @param {object} [overrides] - Fields to replace
   * @returns {object} Catalog entry
   */
  function entry(providerName, model, overrides = {}) {
    return {
      providerName,
      model,
      price: {
        perMillionTokens: { input: 1, output: 1, cachedInput: null },
        prompt: null,
      },
      speed: { prompt: null },
      quality: { prompt: null, commit: null },
      reliability: { prompt: null },
      hidden: false,
      ...overrides,
    };
  }
  const catalog = [
    entry('anthropic', 'claude-haiku-5-5', {
      price: {
        perMillionTokens: { input: 0.1, output: 0.5, cachedInput: 0.01 },
        prompt: null,
      },
      speed: { prompt: 257 },
      quality: { prompt: 37, commit: null },
    }),
    entry('anthropic', 'claude-sonnet-5-5', {
      price: {
        perMillionTokens: { input: 2, output: 10, cachedInput: 0.1 },
        prompt: 0.002,
      },
      speed: { prompt: 147 },
      quality: { prompt: 55, commit: 0.9 },
      reliability: { prompt: 0.75 },
    }),
    entry('groq', 'openai/gpt-oss-20b', {
      speed: { prompt: 176 },
    }),
    entry('groq', 'openai/gpt-oss-120b', {
      price: {
        perMillionTokens: { input: 0.15, output: 0.6, cachedInput: null },
        prompt: null,
      },
      speed: { prompt: 256 },
      quality: { prompt: 4, commit: null },
    }),
    entry('unconfigured', 'ghost-1'),
  ];

  it('lists the global aliases, then the aliases of each provider sorted by name, then the unaliased catalog models', () => {
    const actual = listModels(config, catalog);

    expect(actual.map((row) => row.alias)).toEqual([
      'small',
      'large',
      'anthropic/haiku',
      'anthropic/sonnet',
      'groq/gpt-oss-20b',
      'groq/openai/gpt-oss-120b',
    ]);
  });

  it('does not list a catalog model twice when an alias points to it', () => {
    const actual = listModels(config, catalog);

    const models = actual
      .filter((row) => row.providerName === 'groq')
      .map((row) => row.model);
    expect(models).toEqual([
      'openai/gpt-oss-20b',
      'openai/gpt-oss-20b',
      'openai/gpt-oss-120b',
    ]);
  });

  it('does not list the models of a provider missing from the configuration', () => {
    const actual = listModels(config, catalog);

    expect(actual.map((row) => row.model)).not.toContain('ghost-1');
  });

  it('gives an alias the provider and the model it resolves to, with the price, speed, quality and reliability of its catalog entry', () => {
    const actual = listModels(config, catalog);

    expect(actual).toHaveProperty('1', {
      alias: 'large',
      providerName: 'anthropic',
      protocol: 'anthropic',
      model: 'claude-sonnet-5-5',
      vendor: 'anthropic',
      price: {
        perMillionTokens: { input: 2, output: 10, cachedInput: 0.1 },
        prompt: 0.002,
      },
      speed: { prompt: 147 },
      quality: { prompt: 55, commit: 0.9 },
      reliability: { prompt: 0.75 },
      hidden: false,
      stale: true,
    });
  });

  describe('stale measures', () => {
    const current = '0123456789abcdef';
    const catalogWith = (fingerprint) => [
      entry('anthropic', 'claude-haiku-5-5', { fingerprint }),
    ];
    const staleOf = (rows) => _.find(rows, { model: 'claude-haiku-5-5' }).stale;

    it.each([
      { title: 'absent', fingerprint: undefined, expected: true },
      { title: 'different', fingerprint: 'fedcba9876543210', expected: true },
      { title: 'current', fingerprint: current, expected: false },
    ])(
      'flags a measure with a $title fingerprint as stale: $expected',
      ({ fingerprint, expected }) => {
        const actual = listModels(config, catalogWith(fingerprint), {
          fingerprint: current,
        });

        expect(staleOf(actual)).toEqual(expected);
      },
    );

    it('flags a model missing from the catalog as stale', () => {
      const actual = listModels(config, [], { fingerprint: current });

      expect(actual[0]).toHaveProperty('stale', true);
    });
  });

  it('gives the catalog values of a model without alias', () => {
    const actual = listModels(config, catalog);

    expect(actual[5]).toMatchObject({
      model: 'openai/gpt-oss-120b',
      price: {
        perMillionTokens: { input: 0.15, output: 0.6, cachedInput: null },
      },
      speed: { prompt: 256 },
      quality: { prompt: 4, commit: null },
    });
  });

  it('keeps a null measure as null', () => {
    const actual = listModels(config, catalog);

    expect(actual[4]).toMatchObject({
      speed: { prompt: 176 },
      quality: { prompt: null, commit: null },
    });
  });

  it('gives nulls to an alias whose model is missing from the catalog', () => {
    const actual = listModels(config, []);

    expect(actual[0]).toMatchObject({
      alias: 'small',
      price: null,
      quality: null,
      reliability: null,
      speed: null,
      hidden: false,
    });
  });

  describe('hidden models', () => {
    const hiddenCatalog = _.map(catalog, (item) =>
      item.model === 'claude-haiku-5-5' ? { ...item, hidden: true } : item,
    );

    it('hides a model with hidden: true by default, with all its aliases', () => {
      const actual = listModels(config, hiddenCatalog);

      expect(_.map(actual, 'model')).not.toContain('claude-haiku-5-5');
      expect(_.map(actual, 'alias')).not.toContain('anthropic/haiku');
    });

    it('shows a hidden model with all: true', () => {
      const actual = listModels(config, hiddenCatalog, { all: true });

      expect(_.map(actual, 'alias')).toContain('anthropic/haiku');
      expect(
        actual.find((row) => row.alias === 'anthropic/haiku'),
      ).toHaveProperty('hidden', true);
    });
  });

  it.each([
    {
      title: 'the prefix of the model',
      input: 'groq/gpt-oss-20b',
      vendor: 'openai',
    },
    {
      title: 'the family of the model',
      input: 'anthropic/haiku',
      vendor: 'anthropic',
    },
  ])('finds the vendor from $title', ({ input, vendor }) => {
    const actual = listModels(config, catalog);

    expect(actual.find((row) => row.alias === input)).toHaveProperty(
      'vendor',
      vendor,
    );
  });

  it.each([
    { input: 'gemma-3-27b', vendor: 'google' },
    { input: 'mystery-1', vendor: 'acme' },
    { input: 'Qwen/Qwen3.5-9B', vendor: 'alibaba' },
    { input: 'zai-org/GLM-5.3', vendor: 'zai' },
    { input: 'Prism-ML/Ternary-Bonsai-27B', vendor: 'prism-ml' },
  ])('finds $vendor as the vendor of $input', ({ input, vendor }) => {
    const actual = listModels({ providers: { acme: { protocol: 'openai' } } }, [
      entry('acme', input),
    ]);

    expect(actual[0]).toHaveProperty('vendor', vendor);
  });
});
