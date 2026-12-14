import { firostError } from 'firost';
import { __, llmPrompt } from '../__lib/llmPrompt.js';

describe('llmPrompt', () => {
  const config = {
    providers: {
      groq: {
        upstream: 'https://groq.example.com',
        secret: 'GROQ_SECRET',
        apiPath: 'openai/v1',
        protocol: 'openai',
        knownModels: ['openai/gpt-oss-120b'],
      },
      anthropic: {
        upstream: 'https://anthropic.example.com',
        secret: 'ANTHROPIC_SECRET',
        apiPath: 'v1',
        protocol: 'anthropic',
        knownModels: ['claude-haiku-4-5-20251001'],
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
    vi.spyOn(__, 'getApiAccess').mockImplementation((access) => ({
      baseUrl: access.upstream,
      key: `${access.secret}-key`,
    }));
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

  it('sends the OpenAI request for Groq to the upstream of its provider', async () => {
    await llmPrompt({
      model: 'groq/openai/gpt-oss-120b',
      system: 'Be brief',
      prompt: 'say ok',
    });

    expect(__.getApiAccess).toHaveBeenCalledWith({
      upstream: 'https://groq.example.com',
      secret: 'GROQ_SECRET',
    });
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
      },
    });
  });

  it('asks for the access with the upstream and the secret of the provider', async () => {
    __.callModel.mockReturnValue({
      type: 'message',
      content: [{ type: 'text', text: 'claude ok' }],
    });

    await llmPrompt({ model: 'anthropic/claude-haiku', prompt: 'hi' });

    expect(__.getApiAccess).toHaveBeenCalledWith({
      upstream: 'https://anthropic.example.com',
      secret: 'ANTHROPIC_SECRET',
    });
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
        max_tokens: 4096,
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

    expect(__.getApiAccess).toHaveBeenCalledWith({
      upstream: 'https://anthropic2.example.com',
      secret: 'ANTHROPIC_SECOND_SECRET',
    });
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
    __.getApiAccess.mockImplementation(() => {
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

  it('sends a model that is not in the known models as is', async () => {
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
