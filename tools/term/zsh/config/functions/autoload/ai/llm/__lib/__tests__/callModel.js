import { _ } from 'golgoth';
import { __, callModel } from '../callModel.js';

describe('callModel', () => {
  const request = {
    url: 'https://api.example.com/v1/chat/completions',
    headers: { Authorization: 'Bearer secret' },
    body: { model: 'model-a' },
  };

  /**
   * Fake a fetch Response
   * @param {number} status - HTTP status
   * @param {string} body - Raw body
   * @returns {object} Response-like object
   */
  function fakeResponse(status, body) {
    return {
      ok: status >= 200 && status < 300,
      status,
      text: vi.fn().mockReturnValue(body),
    };
  }

  beforeEach(() => {
    vi.spyOn(__, 'fetch').mockReturnValue(
      fakeResponse(200, '{"choices":[{"message":{"content":"ok"}}]}'),
    );
  });

  it('POSTs the JSON body to the url and returns the parsed reply', async () => {
    const actual = await callModel(request);

    expect(__.fetch).toHaveBeenCalledWith(request.url, {
      method: 'POST',
      headers: request.headers,
      body: '{"model":"model-a"}',
    });
    expect(actual).toEqual({ choices: [{ message: { content: 'ok' } }] });
  });

  it('sends the request with a 10 minute timeout for the headers and the body, not the 5 minutes of fetch', async () => {
    __.fetch.mockRestore();
    vi.spyOn(__, 'undiciFetch').mockReturnValue('ok');

    const actual = await __.fetch('https://api.example.com', {
      method: 'POST',
    });

    expect(actual).toEqual('ok');
    const [url, options] = __.undiciFetch.mock.calls[0];
    expect(url).toEqual('https://api.example.com');
    expect(options).toHaveProperty('method', 'POST');
    // undici keeps its options under a private symbol
    const optionsSymbol = _.find(
      Object.getOwnPropertySymbols(options.dispatcher),
      (symbol) => symbol.description === 'options',
    );
    expect(options.dispatcher[optionsSymbol]).toMatchObject({
      headersTimeout: 10 * 60 * 1000,
      bodyTimeout: 10 * 60 * 1000,
    });
  });

  it.each([
    {
      title: '401',
      status: 401,
      body: '{"error":{"message":"Invalid API Key"}}',
      expected: 'Authentication failed (HTTP 401): Invalid API Key',
    },
    {
      title: '529 with an Anthropic error body',
      status: 529,
      body: '{"type":"error","error":{"type":"overloaded_error","message":"Overloaded"}}',
      expected: 'Provider error (HTTP 529): Overloaded',
    },
    {
      title: '429',
      status: 429,
      body: '{"error":{"message":"Rate limit reached"}}',
      expected: 'Rate limit reached (HTTP 429): Rate limit reached',
    },
    {
      title: '500',
      status: 500,
      body: '{"error":{"message":"Internal error"}}',
      expected: 'Provider error (HTTP 500): Internal error',
    },
    {
      title: '500 with a body that is not JSON',
      status: 500,
      body: '<html>Bad gateway</html>',
      expected: 'Provider error (HTTP 500)',
    },
  ])(
    'throws a readable message on $title',
    async ({ status, body, expected }) => {
      __.fetch.mockReturnValue(fakeResponse(status, body));

      let actual = null;
      try {
        await callModel(request);
      } catch (error) {
        actual = error;
      }

      expect(actual).toHaveProperty('message', expected);
    },
  );

  it('throws a readable message when the network fails', async () => {
    __.fetch.mockImplementation(() => {
      throw new TypeError('fetch failed');
    });

    let actual = null;
    try {
      await callModel(request);
    } catch (error) {
      actual = error;
    }

    expect(actual).toHaveProperty('message', 'Network error: fetch failed');
  });

  it('adds the code and message of the cause to a network error', async () => {
    __.fetch.mockImplementation(() => {
      const cause = new Error('read ECONNRESET');
      cause.code = 'ECONNRESET';
      throw new TypeError('fetch failed', { cause });
    });

    let actual = null;
    try {
      await callModel(request);
    } catch (error) {
      actual = error;
    }

    expect(actual).toHaveProperty(
      'message',
      'Network error: fetch failed (ECONNRESET: read ECONNRESET)',
    );
  });
});
