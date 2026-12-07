import { listModels } from '../__lib/listModels.js';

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
        knownModels: ['openai/gpt-oss-20b', 'openai/gpt-oss-120b'],
        aliases: { 'gpt-oss-20b': 'openai/gpt-oss-20b' },
      },
      anthropic: {
        protocol: 'anthropic',
        knownModels: ['claude-haiku-5-5', 'claude-sonnet-5-5'],
        aliases: { haiku: 'claude-haiku-5-5', sonnet: 'claude-sonnet-5-5' },
      },
    },
  };

  it('lists the global aliases, then the aliases of each provider sorted by name', () => {
    const actual = listModels(config);

    expect(actual.map((row) => row.alias)).toEqual([
      'small',
      'large',
      'anthropic/haiku',
      'anthropic/sonnet',
      'groq/gpt-oss-20b',
      'groq/openai/gpt-oss-120b',
    ]);
  });

  it('gives an alias the provider and the model it resolves to', () => {
    const actual = listModels(config);

    expect(actual).toHaveProperty('1', {
      alias: 'large',
      providerName: 'anthropic',
      protocol: 'anthropic',
      model: 'claude-sonnet-5-5',
      vendor: 'anthropic',
    });
  });

  it('names a model without alias by its provider/model path', () => {
    const actual = listModels(config);

    expect(actual[5]).toHaveProperty('model', 'openai/gpt-oss-120b');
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
    const actual = listModels(config);

    expect(actual.find((row) => row.alias === input)).toHaveProperty(
      'vendor',
      vendor,
    );
  });

  it.each([
    { input: 'gemma-3-27b', vendor: 'google' },
    { input: 'mystery-1', vendor: 'acme' },
  ])('finds $vendor as the vendor of $input', ({ input, vendor }) => {
    const actual = listModels({
      providers: {
        acme: { protocol: 'openai', knownModels: [input] },
      },
    });

    expect(actual[0]).toHaveProperty('vendor', vendor);
  });
});
