import { buildRequest } from '../buildRequest.js';

describe('buildRequest', () => {
  const provider = { baseUrl: 'https://api.groq.com/openai/v1' };

  it('targets the chat completions endpoint with a bearer header', () => {
    const actual = buildRequest({
      provider,
      model: 'openai/gpt-oss-120b',
      apiKey: 'secret',
      prompt: 'say ok',
    });

    expect(actual).toEqual({
      url: 'https://api.groq.com/openai/v1/chat/completions',
      headers: {
        Authorization: 'Bearer secret',
        'Content-Type': 'application/json',
      },
      body: {
        model: 'openai/gpt-oss-120b',
        messages: [{ role: 'user', content: 'say ok' }],
      },
    });
  });

  it.each([
    {
      title: 'puts the system prompt first when given',
      input: 'Be brief',
      expected: [
        { role: 'system', content: 'Be brief' },
        { role: 'user', content: 'say ok' },
      ],
    },
    {
      title: 'ignores an empty system prompt',
      input: '',
      expected: [{ role: 'user', content: 'say ok' }],
    },
  ])('$title', ({ input, expected }) => {
    const actual = buildRequest({
      provider,
      model: 'openai/gpt-oss-120b',
      apiKey: 'secret',
      system: input,
      prompt: 'say ok',
    });

    expect(actual).toHaveProperty('body.messages', expected);
  });
});
