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
      anthropic: {
        baseUrl: 'https://api.anthropic.com/v1',
        apiKeyEnv: 'ANTHROPIC_API_KEY',
        protocol: 'anthropic',
        models: ['claude-haiku-4-5-20251001'],
      },
    },
  };

  beforeEach(() => {
    vi.spyOn(__, 'loadConfig').mockReturnValue(config);
    vi.spyOn(__, 'getEnv').mockImplementation((name) =>
      ['GROQ_API_KEY', 'ANTHROPIC_API_KEY'].includes(name)
        ? 'secret'
        : undefined,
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

  it('sends the Messages request and reads the reply for Claude', async () => {
    __.callModel.mockReturnValue({
      type: 'message',
      content: [{ type: 'text', text: 'claude ok' }],
    });

    const actual = await llmPrompt({
      model: 'anthropic/claude-haiku-4-5-20251001',
      system: 'Be brief',
      prompt: 'say ok',
    });

    expect(actual).toEqual('claude ok');
    expect(__.callModel).toHaveBeenCalledWith({
      url: 'https://api.anthropic.com/v1/messages',
      headers: {
        'x-api-key': 'secret',
        'anthropic-version': '2026-10-21',
        'content-type': 'application/json',
      },
      body: {
        model: 'claude-haiku-4-5-20251001',
        max_tokens: 4096,
        system: 'Be brief',
        messages: [{ role: 'user', content: 'say ok' }],
      },
    });
  });

  it('throws readably on an Anthropic error body', async () => {
    __.callModel.mockReturnValue({
      type: 'error',
      error: { type: 'overloaded_error', message: 'Overloaded' },
    });

    let actual = null;
    try {
      await llmPrompt({
        model: 'anthropic/claude-haiku-4-5-20251001',
        prompt: 'say ok',
      });
    } catch (error) {
      actual = error;
    }

    expect(actual).toHaveProperty('message', 'Provider error: Overloaded');
  });

  it.each([
    {
      title: 'Groq',
      model: 'groq/openai/gpt-oss-120b',
      expected: 'Missing API key, set GROQ_API_KEY',
    },
    {
      title: 'Anthropic',
      model: 'anthropic/claude-haiku-4-5-20251001',
      expected: 'Missing API key, set ANTHROPIC_API_KEY',
    },
  ])(
    'throws naming the key variable when the $title key is missing',
    async ({ model, expected }) => {
      __.getEnv.mockReturnValue(undefined);

      let actual = null;
      try {
        await llmPrompt({ model, prompt: 'say ok' });
      } catch (error) {
        actual = error;
      }

      expect(actual).toHaveProperty('message', expected);
      expect(__.callModel).not.toHaveBeenCalled();
    },
  );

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
