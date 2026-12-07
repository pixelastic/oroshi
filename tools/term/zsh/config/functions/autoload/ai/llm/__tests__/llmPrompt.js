import { __, llmPrompt } from '../__lib/llmPrompt.js';

describe('llmPrompt', () => {
  const config = {
    providers: {
      groq: {
        baseUrl: 'https://api.groq.com/openai/v1',
        apiKeyEnv: 'GROQ_API_KEY',
        protocol: 'openai',
        models: ['openai/gpt-oss-120b'],
      },
    },
  };

  beforeEach(() => {
    vi.spyOn(__, 'loadConfig').mockReturnValue(config);
    vi.spyOn(__, 'getEnv').mockImplementation((name) =>
      name === 'GROQ_API_KEY' ? 'secret' : undefined,
    );
    vi.spyOn(__, 'callModel').mockReturnValue({
      choices: [{ message: { content: 'ok' } }],
    });
  });

  it('returns the reply text of the model', async () => {
    const actual = await llmPrompt({
      model: 'groq/openai/gpt-oss-120b',
      prompt: 'say ok',
    });

    expect(actual).toEqual('ok');
  });

  it('sends the OpenAI request for Groq, system prompt included', async () => {
    await llmPrompt({
      model: 'groq/openai/gpt-oss-120b',
      system: 'Be brief',
      prompt: 'say ok',
    });

    expect(__.callModel).toHaveBeenCalledWith({
      url: 'https://api.groq.com/openai/v1/chat/completions',
      headers: {
        Authorization: 'Bearer secret',
        'Content-Type': 'application/json',
      },
      body: {
        model: 'openai/gpt-oss-120b',
        messages: [
          { role: 'system', content: 'Be brief' },
          { role: 'user', content: 'say ok' },
        ],
      },
    });
  });

  it('throws naming the key variable when the key is missing', async () => {
    __.getEnv.mockReturnValue(undefined);

    let actual = null;
    try {
      await llmPrompt({ model: 'groq/openai/gpt-oss-120b', prompt: 'say ok' });
    } catch (error) {
      actual = error;
    }

    expect(actual).toHaveProperty(
      'message',
      'Missing API key, set GROQ_API_KEY',
    );
    expect(__.callModel).not.toHaveBeenCalled();
  });

  it('throws before any request when the model is not allowed', async () => {
    let actual = null;
    try {
      await llmPrompt({ model: 'groq/some-model', prompt: 'say ok' });
    } catch (error) {
      actual = error;
    }

    expect(actual).toHaveProperty(
      'message',
      'Unknown model "some-model" for provider "groq", allowed: openai/gpt-oss-120b',
    );
    expect(__.callModel).not.toHaveBeenCalled();
  });

  it('lets the configuration error through', async () => {
    __.loadConfig.mockImplementation(() => {
      throw new Error('Invalid configuration (llm.jsonc): bad');
    });

    let actual = null;
    try {
      await llmPrompt({ model: 'groq/openai/gpt-oss-120b', prompt: 'say ok' });
    } catch (error) {
      actual = error;
    }

    expect(actual).toHaveProperty(
      'message',
      'Invalid configuration (llm.jsonc): bad',
    );
    expect(__.callModel).not.toHaveBeenCalled();
  });
});
