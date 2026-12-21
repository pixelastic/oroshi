import { __, promptWithRetries } from '../promptWithRetries.js';

describe('promptWithRetries', () => {
  const path = 'groq/test-model';
  const reply = { answer: 'ok', stats: null, timedOut: false };
  const rateLimit = () => {
    throw new Error('Rate limit reached (HTTP 429)');
  };
  const run = () => promptWithRetries({ path, prompt: 'hi', timeoutMs: 1000 });

  beforeEach(() => {
    __.limiters.clear();
    vi.spyOn(__, 'promptModel').mockReturnValue(reply);
    vi.spyOn(__, 'retryDelay').mockReturnValue(0);
  });

  it('sends the prompt to the Model and returns its reply', async () => {
    const actual = await run();

    expect(actual).toEqual(reply);
    expect(__.promptModel).toHaveBeenCalledWith({
      path,
      prompt: 'hi',
      timeoutMs: 1000,
    });
    expect(__.retryDelay).not.toHaveBeenCalled();
  });

  it('retries a rate limit, then returns the reply', async () => {
    __.promptModel
      .mockImplementationOnce(rateLimit)
      .mockImplementationOnce(rateLimit)
      .mockImplementationOnce(rateLimit);

    const actual = await run();

    expect(actual).toEqual(reply);
    expect(__.promptModel).toHaveBeenCalledTimes(4);
  });

  it('throws the rate limit error when no retry is left', async () => {
    __.promptModel.mockImplementation(rateLimit);
    __.retryDelay.mockReturnValue(undefined);

    let actual = null;
    try {
      await run();
    } catch (error) {
      actual = error;
    }

    expect(actual).toHaveProperty('message', 'Rate limit reached (HTTP 429)');
    expect(__.promptModel).toHaveBeenCalledTimes(1);
  });

  it('throws any other error at once', async () => {
    __.promptModel.mockImplementation(() => {
      throw new Error('Authentication failed (HTTP 401)');
    });
    __.retryDelay.mockRestore();

    let actual = null;
    try {
      await run();
    } catch (error) {
      actual = error;
    }

    expect(actual).toHaveProperty(
      'message',
      'Authentication failed (HTTP 401)',
    );
    expect(__.promptModel).toHaveBeenCalledTimes(1);
  });

  it('shares one limiter per Model', () => {
    const first = __.getLimiter('groq/a');
    const second = __.getLimiter('groq/a');
    const other = __.getLimiter('groq/b');

    expect(first).toBe(second);
    expect(first).not.toBe(other);
  });

  describe('retryDelay', () => {
    beforeEach(() => {
      __.retryDelay.mockRestore();
    });

    it.each([
      {
        title: 'Wait given by the provider, plus a margin',
        message: 'Rate limit reached (HTTP 429): Please try again in 3.0375s.',
        retryCount: 0,
        expected: 3538,
      },
      {
        title: 'Wait given in milliseconds',
        message: 'Rate limit reached (HTTP 429): Please try again in 250ms.',
        retryCount: 0,
        expected: 750,
      },
      {
        title: 'No wait given, first retry',
        message: 'Rate limit reached (HTTP 429)',
        retryCount: 0,
        expected: 1000,
      },
      {
        title: 'No wait given, third retry',
        message: 'Rate limit reached (HTTP 429)',
        retryCount: 2,
        expected: 4000,
      },
      {
        title: 'Not a rate limit',
        message: 'Authentication failed (HTTP 401)',
        retryCount: 0,
        expected: undefined,
      },
      {
        title: 'No retry left',
        message: 'Rate limit reached (HTTP 429)',
        retryCount: 5,
        expected: undefined,
      },
    ])('$title', ({ message, retryCount, expected }) => {
      const actual = __.retryDelay(new Error(message), retryCount);

      expect(actual).toEqual(expected);
    });
  });
});
