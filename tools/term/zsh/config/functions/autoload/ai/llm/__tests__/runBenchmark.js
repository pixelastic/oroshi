import { __, runBenchmark } from '../__lib/runBenchmark.js';

describe('runBenchmark', () => {
  const problems = [
    { name: 'json', statement: 'Make JSON', testCount: 7 },
    { name: 'sort', statement: 'Make a sort', testCount: 4 },
  ];
  const stats = {
    inputTokens: 10,
    outputTokens: 20,
    tokensPerSecond: 30,
    cost: 0.5,
  };
  let events;
  beforeEach(() => {
    events = [];
    vi.spyOn(__, 'promptModel').mockImplementation(({ prompt }) => {
      events.push(`call ${prompt}`);
      return { answer: `answer ${prompt}`, stats, timedOut: false };
    });
    vi.spyOn(__, 'scoreAnswer').mockImplementation((problem, answer) => {
      events.push(`score ${answer}`);
      const passed = answer === '' ? 0 : problem.testCount - 1;
      return { passed, total: problem.testCount };
    });
  });
  const run = (options = {}) =>
    runBenchmark({
      path: 'groq/model',
      problems,
      attempts: 3,
      timeoutMs: 1000,
      onProgress: () => {},
      ...options,
    });

  it('calls the Model attempts times per problem, one call after the other', async () => {
    await run();

    const actual = events.filter((event) => event.startsWith('call'));
    expect(actual).toEqual([
      'call Make JSON',
      'call Make JSON',
      'call Make JSON',
      'call Make a sort',
      'call Make a sort',
      'call Make a sort',
    ]);
    expect(__.promptModel).toHaveBeenCalledWith({
      path: 'groq/model',
      prompt: 'Make JSON',
      timeoutMs: 1000,
    });
  });

  it('scores the answers only after the last call', async () => {
    await run();

    const firstScore = events.findIndex((event) => event.startsWith('score'));
    const lastCall = events.findLastIndex((event) => event.startsWith('call'));
    expect(firstScore).toBeGreaterThan(lastCall);
  });

  it('returns one run per call, with its score and stats', async () => {
    const actual = await run({ attempts: 1 });

    expect(actual).toEqual([
      {
        problem: 'json',
        attempt: 1,
        passed: 6,
        total: 7,
        timedOut: false,
        stats,
      },
      {
        problem: 'sort',
        attempt: 1,
        passed: 3,
        total: 4,
        timedOut: false,
        stats,
      },
    ]);
  });

  it('counts a call that times out as a failed run, and goes on', async () => {
    __.promptModel.mockReturnValueOnce({
      answer: '',
      stats: null,
      timedOut: true,
    });

    const actual = await run({ attempts: 2, problems: [problems[0]] });

    expect(actual).toEqual([
      {
        problem: 'json',
        attempt: 1,
        passed: 0,
        total: 7,
        timedOut: true,
        stats: null,
      },
      {
        problem: 'json',
        attempt: 2,
        passed: 6,
        total: 7,
        timedOut: false,
        stats,
      },
    ]);
    expect(__.scoreAnswer).toHaveBeenCalledWith(problems[0], '');
  });

  it('lets the error of a failed call stop the batch', async () => {
    __.promptModel.mockImplementation(() => {
      throw new Error('Unknown secret GROQ_API_KEY');
    });

    let actual = null;
    try {
      await run();
    } catch (error) {
      actual = error;
    }

    expect(actual).toHaveProperty('message', 'Unknown secret GROQ_API_KEY');
    expect(__.scoreAnswer).not.toHaveBeenCalled();
  });

  it('reports the progress before each call, then the scoring', async () => {
    const onProgress = vi.fn();

    await run({ attempts: 2, onProgress });

    const calls = onProgress.mock.calls.map(([event]) => event);
    expect(calls).toHaveLength(5);
    expect(calls[0]).toMatchObject({
      phase: 'call',
      step: 1,
      steps: 4,
      problem: 'json',
      problemNumber: 1,
      attempt: 1,
      cost: 0,
    });
    expect(calls[3]).toMatchObject({
      step: 4,
      problem: 'sort',
      problemNumber: 2,
      attempt: 2,
      cost: 1.5,
    });
    expect(calls[3].elapsedMs).toBeGreaterThanOrEqual(0);
    expect(calls[4]).toMatchObject({ phase: 'score' });
  });
});
