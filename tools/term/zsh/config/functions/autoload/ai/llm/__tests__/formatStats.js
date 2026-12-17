import { formatStats } from '../__lib/formatStats.js';

describe('formatStats', () => {
  it('joins model, duration, tokens, speed and cost', () => {
    const actual = formatStats({
      model: 'groq/small',
      durationMs: 1500,
      inputTokens: 10,
      outputTokens: 30,
      cost: 0.00012,
    });

    expect(actual).toEqual(
      'groq/small · 1.50s · 10 in / 30 out tokens · 20 tok/s · $0.000120',
    );
  });

  it('leaves out the unknown tokens and cost', () => {
    const actual = formatStats({
      model: 'groq/small',
      durationMs: 1500,
      inputTokens: null,
      outputTokens: null,
      cost: null,
    });

    expect(actual).toEqual('groq/small · 1.50s');
  });
});
