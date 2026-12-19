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
    vi.spyOn(__, 'promptWithRetries').mockReturnValue(
      answer('feat(a): add a\n'),
    );
  });

  it('sends the input to the Model as it is, and returns the trimmed message', async () => {
    const actual = await run();

    expect(actual).toEqual('feat(a): add a');
    expect(__.promptWithRetries).toHaveBeenCalledWith({
      path,
      prompt: input,
      timeoutMs: 1000,
    });
  });

  it('returns null when the call times out', async () => {
    __.promptWithRetries.mockReturnValue(answer('', true));

    const actual = await run();

    expect(actual).toEqual(null);
  });

  it('returns null when the call fails', async () => {
    __.promptWithRetries.mockImplementation(() => {
      throw new Error('Unknown secret GROQ_API_KEY');
    });

    const actual = await run();

    expect(actual).toEqual(null);
    expect(__.promptWithRetries).toHaveBeenCalledTimes(1);
  });
});
