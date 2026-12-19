import { __, askJudge } from '../__lib/askJudge.js';

describe('askJudge', () => {
  const diff = 'diff --git a/a.js b/a.js\n+const a = 1;';
  const first = 'feat(a): add the a module';
  const second = 'update stuff';
  const answer = (text) => ({
    answer: text,
    stats: { cost: 0.25 },
    timedOut: false,
  });
  const run = () => askJudge({ diff, first, second });

  beforeEach(() => {
    vi.spyOn(__, 'promptModel').mockReturnValue(answer('A'));
    vi.spyOn(__, 'sleep').mockReturnValue(undefined);
  });

  describe('prompt', () => {
    it('asks Claude Opus through the anthropic Provider', async () => {
      await run();

      expect(__.promptModel).toHaveBeenCalledTimes(1);
      const [options] = __.promptModel.mock.calls[0];
      expect(options).toHaveProperty('path', 'anthropic/claude-opus-5-5');
    });

    it('shows the diff and the two messages under the labels A and B', async () => {
      await run();

      const [{ prompt }] = __.promptModel.mock.calls[0];
      expect(prompt).toContain(diff);
      expect(prompt).toContain(`Message A:\n${first}`);
      expect(prompt).toContain(`Message B:\n${second}`);
    });

    it('defines better, and asks for the single letter A or B', async () => {
      await run();

      const [{ prompt }] = __.promptModel.mock.calls[0];
      expect(prompt).toContain('accurate to the diff');
      expect(prompt).toContain('clear');
      expect(prompt).toContain('Conventional Commit');
      expect(prompt).toContain('Answer with only the letter A or B');
    });

    it('never tells which message is the reference or which Model wrote it', async () => {
      await run();

      const [{ prompt }] = __.promptModel.mock.calls[0];
      expect(prompt).not.toMatch(/reference|candidate|model wrote|sonnet/i);
    });
  });

  describe('pick', () => {
    it.each([
      { answer: 'A', expected: 'A' },
      { answer: 'B', expected: 'B' },
      { answer: ' B\n', expected: 'B' },
      { answer: 'a', expected: null },
      { answer: 'A.', expected: null },
      { answer: 'Message A is better', expected: null },
      { answer: 'AB', expected: null },
      { answer: '', expected: null },
    ])('reads "$answer" as $expected', async ({ answer: text, expected }) => {
      __.promptModel.mockReturnValue(answer(text));

      const { pick } = await run();
      expect(pick).toEqual(expected);
    });

    it('reads a call that timed out as unreadable', async () => {
      __.promptModel.mockReturnValue({
        answer: '',
        stats: null,
        timedOut: true,
      });

      const actual = await run();
      expect(actual).toEqual({ pick: null, cost: 0 });
    });
  });

  describe('cost', () => {
    it.each([
      { title: 'the cost of the call', stats: { cost: 0.25 }, expected: 0.25 },
      {
        title: 'zero when the cost is unknown',
        stats: { cost: null },
        expected: 0,
      },
    ])('returns $title', async ({ stats, expected }) => {
      __.promptModel.mockReturnValue({ answer: 'A', stats, timedOut: false });

      const { cost } = await run();
      expect(cost).toEqual(expected);
    });
  });

  describe('rate limit', () => {
    const rateLimit = () => {
      throw new Error('Rate limit reached (HTTP 429): slow down');
    };

    it('retries after a short exponential wait, then returns the pick', async () => {
      __.promptModel
        .mockImplementationOnce(rateLimit)
        .mockImplementationOnce(rateLimit)
        .mockReturnValueOnce(answer('B'));

      const actual = await run();

      expect(actual).toEqual({ pick: 'B', cost: 0.25 });
      expect(__.promptModel).toHaveBeenCalledTimes(3);
      expect(__).toHaveProperty('sleep.mock.calls', [[1000], [2000]]);
    });

    it('throws the rate limit error after the last retry', async () => {
      __.promptModel.mockImplementation(rateLimit);

      let actual = null;
      try {
        await run();
      } catch (error) {
        actual = error;
      }

      expect(actual).toHaveProperty(
        'message',
        'Rate limit reached (HTTP 429): slow down',
      );
      // One call, then three retries
      expect(__.promptModel).toHaveBeenCalledTimes(4);
      expect(__).toHaveProperty('sleep.mock.calls', [[1000], [2000], [4000]]);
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
});
