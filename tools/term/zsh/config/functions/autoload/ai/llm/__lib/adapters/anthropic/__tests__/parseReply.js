import { parseReply } from '../parseReply.js';

describe('parseReply', () => {
  it.each([
    {
      title: 'returns the text of the first content block',
      input: { type: 'message', content: [{ type: 'text', text: 'ok' }] },
      expected: 'ok',
    },
    {
      title: 'joins the text blocks, skipping the other blocks',
      input: {
        type: 'message',
        content: [
          { type: 'thinking', thinking: 'hmm' },
          { type: 'text', text: 'first ' },
          { type: 'text', text: 'second' },
        ],
      },
      expected: 'first second',
    },
  ])('$title', ({ input, expected }) => {
    const actual = parseReply(input);

    expect(actual).toEqual(expected);
  });

  it.each([
    {
      title: 'an error body',
      input: {
        type: 'error',
        error: { type: 'overloaded_error', message: 'Overloaded' },
      },
      expected: 'Provider error: Overloaded',
    },
    {
      title: 'no content',
      input: { type: 'message', content: [] },
      expected: 'No text in the model reply',
    },
    {
      title: 'no body',
      input: {},
      expected: 'No text in the model reply',
    },
    {
      title: 'empty text',
      input: { type: 'message', content: [{ type: 'text', text: '' }] },
      expected: 'No text in the model reply',
    },
  ])('throws on $title', ({ input, expected }) => {
    let actual = null;
    try {
      parseReply(input);
    } catch (error) {
      actual = error;
    }

    expect(actual).toHaveProperty('message', expected);
  });
});
