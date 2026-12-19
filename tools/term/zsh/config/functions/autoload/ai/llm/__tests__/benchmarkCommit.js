import { __, benchmarkCommit } from '../__lib/benchmarkCommit.js';

describe('benchmarkCommit', () => {
  const path = 'together/openai/gpt-oss-120b';
  const fixtures = Array.from({ length: 10 }, (_item, index) => ({
    id: `0${index}-fixture`,
    input: `input ${index}`,
    reference: `reference ${index}`,
  }));
  const judged = (verdict) => ({ verdict, cost: 0.01 });
  const onProgress = vi.fn();
  const run = () =>
    benchmarkCommit({
      path,
      catalogPath: '/catalog.jsonc',
      timeoutMs: 1000,
      onProgress,
    });

  beforeEach(() => {
    vi.spyOn(__, 'loadModels').mockReturnValue([
      { providerName: 'together', model: 'openai/gpt-oss-120b' },
    ]);
    vi.spyOn(__, 'loadCommitFixtures').mockReturnValue(fixtures);
    vi.spyOn(__, 'askCandidate').mockImplementation(
      ({ input }) => `message for ${input}`,
    );
    vi.spyOn(__, 'judgePair').mockReturnValue(judged('win'));
    vi.spyOn(__, 'updateCommitQuality').mockReturnValue(undefined);
    onProgress.mockClear();
  });

  describe('score', () => {
    it.each([
      { title: 'wins every fixture', verdict: 'win', score: 1 },
      { title: 'loses every fixture', verdict: 'loss', score: -1 },
      { title: 'ties every fixture', verdict: 'tie', score: 0 },
    ])('is $score when the candidate $title', async ({ verdict, score }) => {
      __.judgePair.mockReturnValue(judged(verdict));

      const actual = await run();

      expect(actual).toHaveProperty('score', score);
      expect(__.updateCommitQuality).toHaveBeenCalledWith({
        providerName: 'together',
        model: 'openai/gpt-oss-120b',
        score,
        filepath: '/catalog.jsonc',
      });
    });

    it('counts a failed candidate call as a loss, without judging it', async () => {
      __.askCandidate.mockImplementation(({ input }) =>
        input === 'input 3' || input === 'input 4' ? null : 'a message',
      );

      const actual = await run();

      expect(actual).toMatchObject({ wins: 8, ties: 0, losses: 2, score: 0.6 });
      expect(__.judgePair).toHaveBeenCalledTimes(8);
    });

    it('sums the cost of the judge', async () => {
      const actual = await run();

      expect(actual.cost).toBeCloseTo(0.1);
    });
  });

  describe('calls', () => {
    it('sends the input of each fixture to the Model, and judges the answer against the reference', async () => {
      await run();

      expect(__.askCandidate).toHaveBeenCalledWith({
        path,
        input: 'input 2',
        timeoutMs: 1000,
      });
      expect(__.judgePair).toHaveBeenCalledWith({
        diff: 'input 2',
        reference: 'reference 2',
        candidate: 'message for input 2',
      });
    });

    it('runs at most 4 fixtures at the same time', async () => {
      let running = 0;
      let maxRunning = 0;
      __.askCandidate.mockImplementation(async () => {
        running += 1;
        maxRunning = Math.max(maxRunning, running);
        await new Promise((resolve) => setTimeout(resolve, 5));
        running -= 1;
        return 'a message';
      });

      await run();

      expect(maxRunning).toEqual(4);
    });
  });

  describe('progress', () => {
    it('reports each finished fixture, with the running counts and cost', async () => {
      __.judgePair.mockImplementation(({ diff }) =>
        judged(diff === 'input 0' ? 'loss' : 'win'),
      );

      await run();

      expect(onProgress).toHaveBeenCalledTimes(10);
      const events = onProgress.mock.calls.map(([event]) => event);
      expect(events[0]).toMatchObject({ done: 1, total: 10 });
      expect(events[9]).toMatchObject({
        done: 10,
        total: 10,
        wins: 9,
        ties: 0,
        losses: 1,
      });
      expect(events[9].cost).toBeCloseTo(0.1);
    });
  });

  describe('unknown Model', () => {
    it.each([
      { title: 'a Model of the Catalog without its Provider', path: 'foo' },
      { title: 'a Model that the Catalog does not list', path: 'groq/nope' },
    ])('throws on $title, and calls nothing', async ({ path: unknown }) => {
      let actual = null;
      try {
        await benchmarkCommit({
          path: unknown,
          catalogPath: '/catalog.jsonc',
          timeoutMs: 1000,
          onProgress,
        });
      } catch (error) {
        actual = error;
      }

      expect(actual).toHaveProperty(
        'message',
        `Unknown model ${unknown}, it is not in the Catalog. List the Models with llm-model-list --all`,
      );
      expect(__.askCandidate).not.toHaveBeenCalled();
      expect(__.updateCommitQuality).not.toHaveBeenCalled();
    });
  });

  it('writes nothing in the Catalog when the judge fails', async () => {
    __.judgePair.mockImplementation(() => {
      throw new Error('Rate limit reached (HTTP 429)');
    });

    let actual = null;
    try {
      await run();
    } catch (error) {
      actual = error;
    }

    expect(actual).toHaveProperty('message', 'Rate limit reached (HTTP 429)');
    expect(__.updateCommitQuality).not.toHaveBeenCalled();
  });
});
