import { isTruncated } from '../isTruncated.js';

describe('isTruncated', () => {
  it.each([
    {
      title: 'is true when the finish reason is length',
      input: {
        choices: [{ finish_reason: 'length', message: { content: '' } }],
      },
      expected: true,
    },
    {
      title: 'is false when the finish reason is stop',
      input: {
        choices: [{ finish_reason: 'stop', message: { content: 'ok' } }],
      },
      expected: false,
    },
    {
      title: 'is false when the reply has no finish reason',
      input: { choices: [{ message: { content: 'ok' } }] },
      expected: false,
    },
    {
      title: 'is false when the reply has no choices',
      input: {},
      expected: false,
    },
  ])('$title', ({ input, expected }) => {
    const actual = isTruncated(input);

    expect(actual).toEqual(expected);
  });
});
