import { parseUsage } from '../parseUsage.js';

describe('parseUsage', () => {
  it.each([
    {
      title: 'returns the input and output tokens',
      input: { usage: { prompt_tokens: 10, completion_tokens: 20 } },
      expected: { inputTokens: 10, outputTokens: 20 },
    },
    {
      title: 'counts the reasoning tokens in the output tokens once',
      input: {
        usage: {
          prompt_tokens: 10,
          completion_tokens: 200,
          completion_tokens_details: { reasoning_tokens: 150 },
        },
      },
      expected: { inputTokens: 10, outputTokens: 200 },
    },
    {
      title: 'returns null when the usage is missing',
      input: {},
      expected: { inputTokens: null, outputTokens: null },
    },
  ])('$title', ({ input, expected }) => {
    const actual = parseUsage(input);

    expect(actual).toEqual(expected);
  });
});
