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
    vi.spyOn(__, 'promptWithRetries').mockReturnValue(answer('A'));
  });

  describe('prompt', () => {
    it('asks Claude Opus through the anthropic Provider', async () => {
      await run();

      expect(__.promptWithRetries).toHaveBeenCalledTimes(1);
      const [options] = __.promptWithRetries.mock.calls[0];
      expect(options).toHaveProperty('path', 'anthropic/claude-opus-5-5');
    });

    it('shows the diff and the two messages under the labels A and B', async () => {
      await run();

      const [{ prompt }] = __.promptWithRetries.mock.calls[0];
      expect(prompt).toContain(diff);
      expect(prompt).toContain(`Message A:\n${first}`);
      expect(prompt).toContain(`Message B:\n${second}`);
    });

    it('defines better, and asks for the single letter A or B', async () => {
      await run();

      const [{ prompt }] = __.promptWithRetries.mock.calls[0];
      expect(prompt).toContain('accurate to the diff');
      expect(prompt).toContain('clear');
      expect(prompt).toContain('Conventional Commit');
      expect(prompt).toContain('Answer with only the letter A or B');
    });

    it('never tells which message is the reference or which Model wrote it', async () => {
      await run();

      const [{ prompt }] = __.promptWithRetries.mock.calls[0];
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
      __.promptWithRetries.mockReturnValue(answer(text));

      const { pick } = await run();
      expect(pick).toEqual(expected);
    });

    it('reads a call that timed out as unreadable', async () => {
      __.promptWithRetries.mockReturnValue({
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
      __.promptWithRetries.mockReturnValue({
        answer: 'A',
        stats,
        timedOut: false,
      });

      const { cost } = await run();
      expect(cost).toEqual(expected);
    });
  });
});
