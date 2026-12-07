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
    baseUrl: 'https://api.example.com/v1',
    apiKeyEnv: 'EXAMPLE_API_KEY',
    protocol: 'openai',
    models: ['model-a'],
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

  it('reads the shipped configuration by default', async () => {
    const actual = await loadConfig();

    expect(actual).toHaveProperty('providers.groq', {
      baseUrl: 'https://api.groq.com/openai/v1',
      apiKeyEnv: 'GROQ_API_KEY',
      protocol: 'openai',
      models: ['openai/gpt-oss-120b', 'openai/gpt-oss-20b'],
    });
  });

  it('reads the shipped Anthropic provider', async () => {
    const actual = await loadConfig();

    expect(actual).toHaveProperty('providers.anthropic', {
      baseUrl: 'https://api.anthropic.com/v1',
      apiKeyEnv: 'ANTHROPIC_API_KEY',
      protocol: 'anthropic',
      models: [
        'claude-haiku-4-5-20251001',
        'claude-haiku-5-5',
        'claude-sonnet-5-5',
        'claude-opus-5-5',
      ],
      aliases: {
        small: 'claude-haiku-5-5',
        medium: 'claude-sonnet-5-5',
        large: 'claude-opus-5-5',
      },
    });
  });

  it('reads the shipped default and global aliases', async () => {
    const actual = await loadConfig();

    expect(actual).toHaveProperty('default', 'medium');
    expect(actual).toHaveProperty('aliases', {
      small: 'groq/openai/gpt-oss-20b',
      medium: 'groq/openai/gpt-oss-120b',
      large: 'anthropic/claude-sonnet-5-5',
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
      config: '{ "providers": ',
      expected: 'invalid JSONC syntax',
    },
    {
      title: 'no providers',
      config: '{}',
      expected: 'providers must be an object',
    },
    {
      title: 'baseUrl missing',
      config: { baseUrl: undefined },
      expected: 'providers.example.baseUrl must be a non-empty string',
    },
    {
      title: 'apiKeyEnv missing',
      config: { apiKeyEnv: undefined },
      expected: 'providers.example.apiKeyEnv must be a non-empty string',
    },
    {
      title: 'unknown protocol',
      config: { protocol: 'carrier-pigeon' },
      expected: 'providers.example.protocol must be one of: openai, anthropic',
    },
    {
      title: 'models empty',
      config: { models: [] },
      expected: 'providers.example.models must be a non-empty list of strings',
    },
    {
      title: 'models not strings',
      config: { models: [42] },
      expected: 'providers.example.models must be a non-empty list of strings',
    },
  ])('throws on $title, naming the problem', async ({ config, expected }) => {
    const content =
      typeof config === 'string'
        ? config
        : JSON.stringify({
            providers: { example: { ...validProvider, ...config } },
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
