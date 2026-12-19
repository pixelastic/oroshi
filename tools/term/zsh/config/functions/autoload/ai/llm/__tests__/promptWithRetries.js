import { __, promptWithRetries } from '../__lib/promptWithRetries.js';

describe('promptWithRetries', () => {
  const path = 'groq/test-model';
  const reply = { answer: 'ok', stats: null, timedOut: false };
  const rateLimit = () => {
    throw new Error('Rate limit reached (HTTP 429)');
  };
  const run = () => promptWithRetries({ path, prompt: 'hi', timeoutMs: 1000 });

  beforeEach(() => {
    vi.spyOn(__, 'promptModel').mockReturnValue(reply);
    vi.spyOn(__, 'sleep').mockReturnValue(undefined);
  });

  it('sends the prompt to the Model and returns its reply', async () => {
    const actual = await run();

    expect(actual).toEqual(reply);
    expect(__.promptModel).toHaveBeenCalledWith({
      path,
      prompt: 'hi',
      timeoutMs: 1000,
    });
    expect(__.sleep).not.toHaveBeenCalled();
  });

  it('retries after 1, 2 and 4 seconds, then returns the reply', async () => {
    __.promptModel
      .mockImplementationOnce(rateLimit)
      .mockImplementationOnce(rateLimit)
      .mockImplementationOnce(rateLimit);

    const actual = await run();

    expect(actual).toEqual(reply);
    expect(__.promptModel).toHaveBeenCalledTimes(4);
    expect(__).toHaveProperty('sleep.mock.calls', [[1000], [2000], [4000]]);
  });

  it('throws the rate limit error after the last retry', async () => {
    __.promptModel.mockImplementation(rateLimit);

    let actual = null;
    try {
      await run();
    } catch (error) {
      actual = error;
    }

    expect(actual).toHaveProperty('message', 'Rate limit reached (HTTP 429)');
    expect(__.promptModel).toHaveBeenCalledTimes(4);
  });

  it('throws any other error at once', async () => {
    __.promptModel.mockImplementation(() => {
      throw new Error('Authentication failed (HTTP 401)');
    });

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
    expect(__.sleep).not.toHaveBeenCalled();
  });
});
