import { computeCost } from '../__lib/computeCost.js';

describe('computeCost', () => {
  const price = {
    perMillionTokens: { input: 1, output: 4, cachedInput: null },
    prompt: null,
  };

  it('prices the tokens from price.perMillionTokens', () => {
    const actual = computeCost({
      inputTokens: 500000,
      outputTokens: 250000,
      price,
    });

    expect(actual).toEqual(1.5);
  });

  it.each([
    ['the price', { inputTokens: 1, outputTokens: 1, price: undefined }],
    ['an input count', { inputTokens: null, outputTokens: 1, price }],
    ['an output count', { inputTokens: 1, outputTokens: null, price }],
  ])('returns null without %s', (_name, options) => {
    expect(computeCost(options)).toEqual(null);
  });
});
