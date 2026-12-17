import { remove, tmpDirectory, write } from 'firost';
import { loadConfig } from '../__lib/loadConfig.js';

describe('loadConfig', () => {
  let testDirectory;
  beforeEach(() => {
    testDirectory = tmpDirectory('llm/loadConfig');
  });
  afterEach(async () => {
    await remove(testDirectory);
  });

  const validProvider = {
    upstream: 'https://api.example.com',
    secret: 'EXAMPLE_API_KEY',
    apiPath: 'v1',
    protocol: 'openai',
    knownModels: ['model-a'],
  };

  /**
   * Write a JSONC configuration file in the test directory
   * @param {string} content - Raw content of the file
   * @returns {Promise<string>} Path of the file
   */
  async function writeConfig(content) {
    const filepath = `${testDirectory}/llm.jsonc`;
    await write(content, filepath);
    return filepath;
  }

  it('reads a JSONC file, comments included', async () => {
    const filepath = await writeConfig(`{
      // Comments are allowed
      "providers": {
        "example": ${JSON.stringify(validProvider)},
      },
    }`);

    const actual = await loadConfig(filepath);

    expect(actual).toEqual({ providers: { example: validProvider } });
  });

  it('accepts a provider without known models', async () => {
    const { knownModels: _knownModels, ...provider } = validProvider;
    const filepath = await writeConfig(
      JSON.stringify({ providers: { example: provider } }),
    );

    const actual = await loadConfig(filepath);

    expect(actual).toEqual({ providers: { example: provider } });
  });

  it('reads the shipped configuration by default', async () => {
    const actual = await loadConfig();

    expect(actual).toHaveProperty('providers.groq', {
      upstream: 'https://api.groq.com',
      secret: 'GROQ_API_KEY',
      apiPath: 'openai/v1',
      protocol: 'openai',
      knownModels: ['openai/gpt-oss-120b', 'openai/gpt-oss-20b'],
      aliases: {
        small: 'openai/gpt-oss-20b',
        medium: 'openai/gpt-oss-120b',
      },
    });
  });

  it('reads the shipped Anthropic provider', async () => {
    const actual = await loadConfig();

    expect(actual).toHaveProperty('providers.anthropic', {
      upstream: 'https://api.anthropic.com',
      secret: 'ANTHROPIC_API_KEY_PRO',
      apiPath: 'v1',
      protocol: 'anthropic',
      knownModels: ['claude-haiku-5-5', 'claude-sonnet-5-5', 'claude-opus-5-5'],
      aliases: {
        small: 'claude-haiku-5-5',
        medium: 'claude-sonnet-5-5',
        large: 'claude-opus-5-5',
      },
    });
  });

  it('reads the shipped Together provider, with no known models and no aliases', async () => {
    const actual = await loadConfig();

    expect(actual).toHaveProperty('providers.together', {
      upstream: 'https://api.together.ai',
      secret: 'TOGETHER_AI_API_KEY',
      apiPath: 'v1',
      protocol: 'openai',
    });
  });

  it('reads the shipped default and global aliases', async () => {
    const actual = await loadConfig();

    expect(actual).toHaveProperty('default', 'medium');
    expect(actual).toHaveProperty('aliases', {
      small: 'groq/small',
      medium: 'groq/medium',
      large: 'anthropic/large',
    });
  });

  it('reads the shipped Anthropic aliases', async () => {
    const actual = await loadConfig();

    expect(actual).toHaveProperty('providers.anthropic.aliases', {
      small: 'claude-haiku-5-5',
      medium: 'claude-sonnet-5-5',
      large: 'claude-opus-5-5',
    });
  });

  it.each([
    {
      title: 'syntax error',
      input: '{ "providers": ',
      expected: 'invalid JSONC syntax',
    },
    {
      title: 'no providers',
      input: '{}',
      expected: 'providers must be an object',
    },
    {
      title: 'upstream missing',
      input: { upstream: undefined },
      expected: 'providers.example.upstream must be a non-empty string',
    },
    {
      title: 'secret missing',
      input: { secret: undefined },
      expected: 'providers.example.secret must be a non-empty string',
    },
    {
      title: 'apiPath missing',
      input: { apiPath: undefined },
      expected: 'providers.example.apiPath must be a non-empty string',
    },
    {
      title: 'unknown protocol',
      input: { protocol: 'carrier-pigeon' },
      expected: 'providers.example.protocol must be one of: openai, anthropic',
    },
    {
      title: 'models not strings',
      input: { knownModels: [42] },
      expected: 'providers.example.knownModels must be a list of strings',
    },
  ])('throws on $title, naming the problem', async ({ input, expected }) => {
    const content =
      typeof input === 'string'
        ? input
        : JSON.stringify({
            providers: { example: { ...validProvider, ...input } },
          });
    const filepath = await writeConfig(content);

    let actual = null;
    try {
      await loadConfig(filepath);
    } catch (error) {
      actual = error;
    }

    expect(actual).toHaveProperty(
      'message',
      `Invalid configuration (${filepath}): ${expected}`,
    );
  });
});
