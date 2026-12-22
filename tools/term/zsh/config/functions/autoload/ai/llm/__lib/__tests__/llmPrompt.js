import { firostError } from 'firost';
import { __, llmPrompt, llmPromptWithStats } from '../llmPrompt.js';

describe('llmPrompt', () => {
  const config = {
    providers: {
      groq: {
        upstream: 'https://groq.example.com',
        secret: 'GROQ_SECRET',
        apiPath: 'openai/v1',
        protocol: 'openai',
      },
      anthropic: {
        upstream: 'https://anthropic.example.com',
        secret: 'ANTHROPIC_SECRET',
        apiPath: 'v1',
        protocol: 'anthropic',
      },
      anthropic_second: {
        upstream: 'https://anthropic2.example.com',
        secret: 'ANTHROPIC_SECOND_SECRET',
        apiPath: 'v1',
        protocol: 'anthropic',
      },
    },
  };

  beforeEach(() => {
    vi.spyOn(__, 'loadConfig').mockReturnValue(config);
    vi.spyOn(__, 'readSecret').mockImplementation((secret) => `${secret}-key`);
    vi.spyOn(__, 'callModel').mockReturnValue({
      choices: [{ message: { content: 'ok' } }],
    });
  });

  it('throws for a reply cut off at the token limit', async () => {
    __.callModel.mockReturnValue({
      choices: [{ finish_reason: 'length', message: { content: null } }],
    });

    let actual = null;
    try {
      await llmPrompt({ model: 'groq/openai/gpt-oss-120b', prompt: 'say ok' });
    } catch (error) {
      actual = error;
    }

    expect(actual).toHaveProperty(
      'message',
      'The model reply was cut off at the token limit',
    );
  });

  it('returns the reply text of the model', async () => {
    const actual = await llmPrompt({
      model: 'groq/openai/gpt-oss-120b',
      prompt: 'say ok',
    });

    expect(actual).toEqual('ok');
  });

  it('sends the OpenAI request for Groq to the upstream of its provider', async () => {
    await llmPrompt({
      model: 'groq/openai/gpt-oss-120b',
      system: 'Be brief',
      prompt: 'say ok',
    });

    expect(__.readSecret).toHaveBeenCalledWith('GROQ_SECRET');
    expect(__.callModel).toHaveBeenCalledWith({
      url: 'https://groq.example.com/openai/v1/chat/completions',
      headers: {
        Authorization: 'Bearer GROQ_SECRET-key',
        'Content-Type': 'application/json',
      },
      body: {
        model: 'openai/gpt-oss-120b',
        messages: [
          { role: 'system', content: 'Be brief' },
          { role: 'user', content: 'say ok' },
        ],
        max_tokens: 16384,
      },
    });
  });

  it('asks for the access with the upstream and the secret of the provider', async () => {
    __.callModel.mockReturnValue({
      type: 'message',
      content: [{ type: 'text', text: 'claude ok' }],
    });

    await llmPrompt({ model: 'anthropic/claude-haiku', prompt: 'hi' });

    expect(__.readSecret).toHaveBeenCalledWith('ANTHROPIC_SECRET');
  });

  it('sends the Messages request, key in its header, and reads the reply for Claude', async () => {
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
      url: 'https://anthropic.example.com/v1/messages',
      headers: {
        'x-api-key': 'ANTHROPIC_SECRET-key',
        'anthropic-version': '2026-10-21',
        'content-type': 'application/json',
      },
      body: {
        model: 'claude-haiku-4-5-20251001',
        max_tokens: 16384,
        system: 'Be brief',
        messages: [{ role: 'user', content: 'say ok' }],
      },
    });
  });

  it('selects the key of the account of the provider', async () => {
    __.callModel.mockReturnValue({
      type: 'message',
      content: [{ type: 'text', text: 'second ok' }],
    });

    await llmPrompt({ model: 'anthropic_second/claude-haiku', prompt: 'hi' });

    expect(__.readSecret).toHaveBeenCalledWith('ANTHROPIC_SECOND_SECRET');
    expect(__.callModel).toHaveBeenCalledWith(
      expect.objectContaining({
        url: 'https://anthropic2.example.com/v1/messages',
        headers: expect.objectContaining({
          'x-api-key': 'ANTHROPIC_SECOND_SECRET-key',
        }),
      }),
    );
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

  it('lets the missing secret error through, without calling the model', async () => {
    __.readSecret.mockImplementation(() => {
      throw firostError(
        'API_ACCESS_SECRET_FAILED',
        'Unknown secret GROQ_API_KEY, set it with: secret-write GROQ_API_KEY',
      );
    });

    let actual = null;
    try {
      await llmPrompt({ model: 'groq/openai/gpt-oss-120b', prompt: 'say ok' });
    } catch (error) {
      actual = error;
    }

    expect(actual).toHaveProperty('code', 'API_ACCESS_SECRET_FAILED');
    expect(actual).toHaveProperty(
      'message',
      'Unknown secret GROQ_API_KEY, set it with: secret-write GROQ_API_KEY',
    );
    expect(__.callModel).not.toHaveBeenCalled();
  });

  it('sends a model that has no alias as is', async () => {
    await llmPrompt({ model: 'groq/some-org/some-model', prompt: 'say ok' });

    expect(__.callModel).toHaveBeenCalledWith(
      expect.objectContaining({
        body: expect.objectContaining({ model: 'some-org/some-model' }),
      }),
    );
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

describe('llmPromptWithStats', () => {
  beforeEach(() => {
    vi.spyOn(__, 'loadConfig').mockReturnValue({
      providers: {
        groq: {
          upstream: 'https://groq.example.com',
          secret: 'GROQ_SECRET',
          apiPath: 'openai/v1',
          protocol: 'openai',
        },
      },
    });
    vi.spyOn(__, 'readSecret').mockReturnValue('key');
    vi.spyOn(__, 'callModel').mockReturnValue({
      choices: [{ message: { content: 'ok' } }],
      usage: { prompt_tokens: 1000000, completion_tokens: 500000 },
    });
    vi.spyOn(__, 'findPrice').mockReturnValue({
      perMillionTokens: { input: 1, output: 2, cachedInput: null },
      prompt: null,
    });
  });

  it('returns the text, the tokens and the cost', async () => {
    const actual = await llmPromptWithStats({
      model: 'groq/openai/gpt-oss-120b',
      prompt: 'say ok',
    });

    expect(actual).toHaveProperty('text', 'ok');
    expect(actual).toHaveProperty(
      'stats',
      expect.objectContaining({
        model: 'groq/openai/gpt-oss-120b',
        inputTokens: 1000000,
        outputTokens: 500000,
        cost: 2,
      }),
    );
    expect(actual.stats.durationMs).toBeGreaterThanOrEqual(0);
  });

  it('returns truncated false for a complete reply', async () => {
    const actual = await llmPromptWithStats({
      model: 'groq/openai/gpt-oss-120b',
      prompt: 'say ok',
    });

    expect(actual).toHaveProperty('truncated', false);
  });

  it('returns truncated true, an empty text and the stats for a cut-off reply', async () => {
    __.callModel.mockReturnValue({
      choices: [{ finish_reason: 'length', message: { content: null } }],
      usage: { prompt_tokens: 1000000, completion_tokens: 500000 },
    });

    const actual = await llmPromptWithStats({
      model: 'groq/openai/gpt-oss-120b',
      prompt: 'say ok',
    });

    expect(actual).toHaveProperty('truncated', true);
    expect(actual).toHaveProperty('text', '');
    expect(actual).toHaveProperty(
      'stats',
      expect.objectContaining({
        model: 'groq/openai/gpt-oss-120b',
        inputTokens: 1000000,
        outputTokens: 500000,
        cost: 2,
      }),
    );
    expect(actual.stats.durationMs).toBeGreaterThanOrEqual(0);
  });

  it('still throws on an empty reply that is not cut off', async () => {
    __.callModel.mockReturnValue({
      choices: [{ finish_reason: 'stop', message: { content: '' } }],
    });

    let actual = null;
    try {
      await llmPromptWithStats({
        model: 'groq/openai/gpt-oss-120b',
        prompt: 'say ok',
      });
    } catch (error) {
      actual = error;
    }

    expect(actual).toHaveProperty(
      'message',
      'No text in the model reply (finish_reason: stop)',
    );
  });
});
