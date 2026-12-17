import { parseUsage } from '../parseUsage.js';

describe('parseUsage', () => {
  it.each([
    {
      title: 'returns the input and output tokens',
      input: { usage: { input_tokens: 10, output_tokens: 20 } },
      expected: { inputTokens: 10, outputTokens: 20 },
    },
    {
      title: 'keeps the thinking tokens, already in the output tokens',
      input: {
        usage: { input_tokens: 10, output_tokens: 200 },
        content: [
          { type: 'thinking', thinking: 'hmm' },
          { type: 'text', text: 'ok' },
        ],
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
