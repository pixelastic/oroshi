import { buildRequest } from '../buildRequest.js';

describe('buildRequest', () => {
  const provider = { apiPath: 'v1' };
  const baseUrl = 'https://proxy.example.com/anthropic';

  it('targets the messages endpoint with the key and version headers', () => {
    const actual = buildRequest({
      provider,
      baseUrl,
      model: 'claude-haiku-4-5-20251001',
      apiKey: 'secret',
      prompt: 'say ok',
    });

    expect(actual).toEqual({
      url: 'https://proxy.example.com/anthropic/v1/messages',
      headers: {
        'x-api-key': 'secret',
        'anthropic-version': '2026-10-21',
        'content-type': 'application/json',
      },
      body: {
        model: 'claude-haiku-4-5-20251001',
        max_tokens: 16384,
        messages: [{ role: 'user', content: 'say ok' }],
      },
    });
  });

  it('puts the system prompt in the top-level system field', () => {
    const actual = buildRequest({
      provider,
      baseUrl,
      model: 'claude-haiku-4-5-20251001',
      apiKey: 'secret',
      system: 'Be brief',
      prompt: 'say ok',
    });

    expect(actual).toHaveProperty('body.system', 'Be brief');
    expect(actual).toHaveProperty('body.messages', [
      { role: 'user', content: 'say ok' },
    ]);
  });

  it.each([
    { title: 'absent', input: undefined },
    { title: 'empty', input: '' },
  ])('sends no system field when it is $title', ({ input }) => {
    const actual = buildRequest({
      provider,
      baseUrl,
      model: 'claude-haiku-4-5-20251001',
      apiKey: 'secret',
      system: input,
      prompt: 'say ok',
    });

    expect(actual.body).not.toHaveProperty('system');
  });
});
