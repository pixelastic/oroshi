import { formatFetchError } from '../formatFetchError.js';

describe('formatFetchError', () => {
  const coded = (code, message) => Object.assign(new Error(message), { code });

  it.each([
    {
      title: 'names the cause code and message',
      input: new TypeError('fetch failed', {
        cause: coded('EAI_AGAIN', 'getaddrinfo EAI_AGAIN public.api.bsky.app'),
      }),
      expected:
        'fetch failed (EAI_AGAIN getaddrinfo EAI_AGAIN public.api.bsky.app)',
    },
    {
      title: 'names the deepest cause of a wrapped failure',
      input: new Error('Failed to resolve identity', {
        cause: new TypeError('fetch failed', {
          cause: coded('EAI_AGAIN', 'getaddrinfo EAI_AGAIN plc.directory'),
        }),
      }),
      expected:
        'Failed to resolve identity (EAI_AGAIN getaddrinfo EAI_AGAIN plc.directory)',
    },
    {
      title: 'names the code of a cause without a message',
      input: new TypeError('fetch failed', {
        cause: coded('ECONNREFUSED', ''),
      }),
      expected: 'fetch failed (ECONNREFUSED)',
    },
    {
      title: 'keeps the message of an error without a cause',
      input: new Error('fetch failed'),
      expected: 'fetch failed',
    },
    {
      title: 'masks the credentials of a URL',
      input: new TypeError('fetch failed', {
        cause: new Error('Proxy http://user:p@ss@localhost:3128 refused'),
      }),
      expected: 'fetch failed (Proxy http://***@localhost:3128 refused)',
    },
  ])('$title', ({ input, expected }) => {
    const actual = formatFetchError(input);

    expect(actual).toEqual(expected);
  });
});
