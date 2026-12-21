import { parseReply } from '../parseReply.js';

describe('parseReply', () => {
  it('returns the text of the first choice', () => {
    const actual = parseReply({
      choices: [{ message: { role: 'assistant', content: 'ok' } }],
    });

    expect(actual).toEqual('ok');
  });

  it.each([
    { title: 'no choices', input: { choices: [] } },
    { title: 'no body', input: {} },
    {
      title: 'empty content',
      input: { choices: [{ message: { content: '' } }] },
    },
  ])('throws on $title', ({ input }) => {
    let actual = null;
    try {
      parseReply(input);
    } catch (error) {
      actual = error;
    }

    expect(actual).toHaveProperty('message', 'No text in the model reply');
  });

  it('tells why the reply has no text', () => {
    let actual = null;
    try {
      parseReply({
        choices: [
          {
            finish_reason: 'length',
            message: { content: null, reasoning: 'Let me think' },
          },
        ],
        usage: { completion_tokens: 4096 },
      });
    } catch (error) {
      actual = error;
    }

    expect(actual).toHaveProperty(
      'message',
      'No text in the model reply (finish_reason: length, completion_tokens: 4096, reasoning present)',
    );
  });
});
