import { loadConfig } from '../__lib/loadConfig.js';
import { resolveModel } from '../__lib/resolveModel.js';

describe('resolveModel', () => {
  const groq = {
    upstream: 'https://api.groq.com',
    secret: 'GROQ_API_KEY',
    apiPath: 'openai/v1',
    protocol: 'openai',
    knownModels: ['openai/gpt-oss-120b', 'openai/gpt-oss-20b'],
  };
  const anthropic = {
    upstream: 'https://api.anthropic.com',
    secret: 'ANTHROPIC_API_KEY_PRO',
    apiPath: 'v1',
    protocol: 'anthropic',
    knownModels: ['claude-haiku-5-5', 'claude-sonnet-5-5'],
    aliases: { small: 'claude-haiku-5-5', medium: 'claude-sonnet-5-5' },
  };
  const config = {
    default: 'medium',
    aliases: {
      small: 'groq/openai/gpt-oss-20b',
      medium: 'groq/openai/gpt-oss-120b',
      large: 'anthropic/claude-sonnet-5-5',
    },
    providers: { groq, anthropic },
  };

  it('splits provider and model on the first slash', () => {
    const actual = resolveModel(config, 'groq/openai/gpt-oss-120b');

    expect(actual).toEqual({
      providerName: 'groq',
      provider: groq,
      protocol: 'openai',
      model: 'openai/gpt-oss-120b',
    });
  });

  it.each([
    {
      title: 'a global alias',
      input: 'large',
      expected: { providerName: 'anthropic', model: 'claude-sonnet-5-5' },
    },
    {
      title: 'a global alias to a provider model with slashes',
      input: 'small',
      expected: { providerName: 'groq', model: 'openai/gpt-oss-20b' },
    },
    {
      title: 'a provider alias',
      input: 'anthropic/small',
      expected: { providerName: 'anthropic', model: 'claude-haiku-5-5' },
    },
    {
      title: 'the default when no model is given',
      input: undefined,
      expected: { providerName: 'groq', model: 'openai/gpt-oss-120b' },
    },
    {
      title: 'the global alias over a provider path with the same name',
      config: {
        ...config,
        aliases: {
          ...config.aliases,
          'anthropic/small': 'groq/openai/gpt-oss-20b',
        },
      },
      input: 'anthropic/small',
      expected: { providerName: 'groq', model: 'openai/gpt-oss-20b' },
    },
    {
      title: 'a model that is not in the known models',
      input: 'groq/some-org/some-model',
      expected: { providerName: 'groq', model: 'some-org/some-model' },
    },
    {
      title: 'an unknown name as a model, when the provider has aliases',
      input: 'anthropic/xlarge',
      expected: { providerName: 'anthropic', model: 'xlarge' },
    },
    {
      title: 'a user-added alias with no code change',
      config: { ...config, aliases: { fast: 'anthropic/small' } },
      input: 'fast',
      expected: { providerName: 'anthropic', model: 'claude-haiku-5-5' },
    },
  ])('resolves $title', ({ config: testConfig = config, input, expected }) => {
    const actual = resolveModel(testConfig, input);

    expect(actual).toHaveProperty('providerName', expected.providerName);
    expect(actual).toHaveProperty('model', expected.model);
  });

  describe('with the shipped configuration', () => {
    it.each([
      {
        title: 'a Together model',
        input: 'together/zai-org/GLM-5.3-Flash',
        expected: 'zai-org/GLM-5.3-Flash',
      },
      {
        title: 'a Together model that no list names',
        input: 'together/some-org/unlisted-model',
        expected: 'some-org/unlisted-model',
      },
    ])('resolves $title', async ({ input, expected }) => {
      const shippedConfig = await loadConfig();

      const actual = resolveModel(shippedConfig, input);

      expect(actual).toHaveProperty('providerName', 'together');
      expect(actual).toHaveProperty('protocol', 'openai');
      expect(actual).toHaveProperty('model', expected);
    });
  });

  it.each([
    {
      title: 'no model and no default',
      config: { providers: { groq } },
      input: undefined,
      expected: 'Missing model, use --model provider/model',
    },
    {
      title: 'no provider prefix and no matching alias',
      config,
      input: 'gpt-oss',
      expected:
        'Unknown alias "gpt-oss", allowed: small, medium, large, or use provider/model',
    },
    {
      title: 'no provider prefix and no alias at all',
      config: { providers: { groq } },
      input: 'gpt-oss',
      expected: 'Invalid model "gpt-oss", expected provider/model',
    },
    {
      title: 'unknown provider',
      config,
      input: 'nope/some-model',
      expected: 'Unknown provider "nope", available: groq, anthropic',
    },
  ])('throws on $title', ({ config: testConfig, input, expected }) => {
    let actual = null;
    try {
      resolveModel(testConfig, input);
    } catch (error) {
      actual = error;
    }

    expect(actual).toHaveProperty('message', expected);
  });
});
