import { formatJson } from '../formatJson.js';

describe('formatJson', () => {
  const stats = {
    model: 'groq/openai/gpt-oss-120b',
    durationMs: 2000.4,
    inputTokens: 100,
    outputTokens: 50,
    cost: 0.0012,
  };

  it.each([
    {
      title: 'returns only the response without stats',
      withStats: false,
      expected: { response: 'ok' },
    },
    {
      title: 'adds the model, duration, tokens, speed and cost with stats',
      withStats: true,
      expected: {
        response: 'ok',
        truncated: false,
        stats: {
          model: 'groq/openai/gpt-oss-120b',
          durationMs: 2000,
          inputTokens: 100,
          outputTokens: 50,
          tokensPerSecond: 25,
          cost: 0.0012,
        },
      },
    },
  ])('$title', ({ withStats, expected }) => {
    const actual = JSON.parse(formatJson({ text: 'ok', stats, withStats }));

    expect(actual).toEqual(expected);
  });

  it.each([
    {
      title: 'tokens are missing',
      input: { inputTokens: null, outputTokens: null, cost: null },
    },
    {
      title: 'the duration is zero',
      input: { durationMs: 0 },
    },
  ])('sets tokensPerSecond to null when $title', ({ input }) => {
    const actual = JSON.parse(
      formatJson({
        text: 'ok',
        stats: { ...stats, ...input },
        withStats: true,
      }),
    );

    expect(actual).toHaveProperty('stats.tokensPerSecond', null);
  });

  it.each([
    {
      title: 'prints the truncated flag with stats',
      input: { truncated: true },
      expected: true,
    },
    {
      title: 'prints truncated false by default',
      input: {},
      expected: false,
    },
  ])('$title', ({ input, expected }) => {
    const actual = JSON.parse(
      formatJson({ text: '', stats, withStats: true, ...input }),
    );

    expect(actual).toHaveProperty('truncated', expected);
  });

  it('keeps quotes and newlines of the reply intact', () => {
    const text = 'line "one"\nline two';
    const actual = JSON.parse(formatJson({ text, stats, withStats: false }));

    expect(actual).toHaveProperty('response', text);
  });
});
