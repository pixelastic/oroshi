import { resolveModel } from '../__lib/resolveModel.js';

describe('resolveModel', () => {
  const groq = {
    baseUrl: 'https://api.groq.com/openai/v1',
    apiKeyEnv: 'GROQ_API_KEY',
    protocol: 'openai',
    models: ['openai/gpt-oss-120b'],
  };
  const config = { providers: { groq } };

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
      title: 'no model',
      input: undefined,
      expected: 'Missing model, use --model provider/model',
    },
    {
      title: 'no provider prefix',
      input: 'gpt-oss',
      expected: 'Invalid model "gpt-oss", expected provider/model',
    },
    {
      title: 'unknown provider',
      input: 'nope/some-model',
      expected: 'Unknown provider "nope", available: groq',
    },
    {
      title: 'model not allowed',
      input: 'groq/some-model',
      expected:
        'Unknown model "some-model" for provider "groq", allowed: openai/gpt-oss-120b',
    },
  ])('throws on $title', ({ input, expected }) => {
    let actual = null;
    try {
      resolveModel(config, input);
    } catch (error) {
      actual = error;
    }

    expect(actual).toHaveProperty('message', expected);
  });
});
