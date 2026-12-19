import { __, askCandidate } from '../__lib/askCandidate.js';

describe('askCandidate', () => {
  const path = 'groq/test-model';
  const input = 'Write a commit message\n\ndiff --git a/a.js b/a.js';
  const answer = (text, timedOut = false) => ({
    answer: text,
    stats: null,
    timedOut,
  });
  const run = () => askCandidate({ path, input, timeoutMs: 1000 });

  beforeEach(() => {
    vi.spyOn(__, 'promptModel').mockReturnValue(answer('feat(a): add a\n'));
    vi.spyOn(__, 'sleep').mockReturnValue(undefined);
  });

  it('sends the input to the Model as it is, and returns the trimmed message', async () => {
    const actual = await run();

    expect(actual).toEqual('feat(a): add a');
    expect(__.promptModel).toHaveBeenCalledWith({
      path,
      prompt: input,
      timeoutMs: 1000,
    });
  });

  it('returns null when the call times out', async () => {
    __.promptModel.mockReturnValue(answer('', true));

    const actual = await run();

    expect(actual).toEqual(null);
  });

  it('returns null when the call fails', async () => {
    __.promptModel.mockImplementation(() => {
      throw new Error('Unknown secret GROQ_API_KEY');
    });

    const actual = await run();

    expect(actual).toEqual(null);
    expect(__.promptModel).toHaveBeenCalledTimes(1);
  });

  describe('rate limit', () => {
    const rateLimit = () => {
      throw new Error('Rate limit reached (HTTP 429)');
    };

    it('retries after 1, 2 and 4 seconds, then returns the message', async () => {
      __.promptModel
        .mockImplementationOnce(rateLimit)
        .mockImplementationOnce(rateLimit)
        .mockImplementationOnce(rateLimit);

      const actual = await run();

      expect(actual).toEqual('feat(a): add a');
      expect(__.promptModel).toHaveBeenCalledTimes(4);
      expect(__).toHaveProperty('sleep.mock.calls', [[1000], [2000], [4000]]);
    });

    it('returns null when the rate limit stays', async () => {
      __.promptModel.mockImplementation(rateLimit);

      const actual = await run();

      expect(actual).toEqual(null);
      expect(__.promptModel).toHaveBeenCalledTimes(4);
    });
  });
});
