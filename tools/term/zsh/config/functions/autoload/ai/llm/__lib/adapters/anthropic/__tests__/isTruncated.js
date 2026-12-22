import { isTruncated } from '../isTruncated.js';

describe('isTruncated', () => {
  it.each([
    {
      title: 'is true when the stop reason is max_tokens',
      input: { type: 'message', stop_reason: 'max_tokens', content: [] },
      expected: true,
    },
    {
      title: 'is false when the stop reason is end_turn',
      input: {
        type: 'message',
        stop_reason: 'end_turn',
        content: [{ type: 'text', text: 'ok' }],
      },
      expected: false,
    },
    {
      title: 'is false when the reply has no stop reason',
      input: {},
      expected: false,
    },
  ])('$title', ({ input, expected }) => {
    const actual = isTruncated(input);

    expect(actual).toEqual(expected);
  });
});
