import { computeBenchmarkStats } from '../computeBenchmarkStats.js';

describe('computeBenchmarkStats', () => {
  const price = { perMillionTokens: { input: 1, output: 4 } };
  const run = (overrides) => ({
    passed: 5,
    total: 10,
    timedOut: false,
    stats: {
      inputTokens: 1000,
      outputTokens: 500,
      tokensPerSecond: 50,
    },
    ...overrides,
  });

  it('gives a quality of zero and no speed or cost when a reply was cut off', () => {
    const actual = computeBenchmarkStats(
      [
        run({ passed: 10, total: 10 }),
        run({ passed: 0, total: 10, truncated: true, stats: null }),
      ],
      price,
    );

    expect(actual).toEqual({
      quality: 0,
      speed: null,
      cost: null,
      failure: 'reply cut off at the token limit',
    });
  });

  it.each([
    {
      title: 'over all tests of all runs, from 0 to 1',
      runs: [
        run({ passed: 10, total: 10 }),
        run({ passed: 5, total: 10 }),
        run({ passed: 0, total: 20 }),
      ],
      expected: 0.375,
    },
    {
      title: 'with a timed out run counted as all tests failed',
      runs: [
        run({ passed: 10, total: 10 }),
        run({ passed: 10, total: 10, timedOut: true, stats: null }),
      ],
      expected: 0.5,
    },
  ])('computes the pass rate $title', ({ runs, expected }) => {
    const actual = computeBenchmarkStats(runs, price);

    expect(actual).toHaveProperty('quality', expected);
  });

  it.each([
    { title: 'odd', speeds: [10, 1000, 20], expected: 20 },
    { title: 'even', speeds: [10, 20, 1000, 30], expected: 25 },
  ])('uses the median speed, not the mean ($title)', ({ speeds, expected }) => {
    const runs = speeds.map((tokensPerSecond) =>
      run({ stats: { inputTokens: 1, outputTokens: 1, tokensPerSecond } }),
    );

    const actual = computeBenchmarkStats(runs, price);

    expect(actual).toHaveProperty('speed', expected);
  });

  it('computes the mean cost per response from the tokens and the static price', () => {
    const runs = [
      // 1000 x 1 + 500 x 4 = 3000 per million tokens
      run(),
      // 2000 x 1 + 1000 x 4 = 6000 per million tokens
      run({
        stats: { inputTokens: 2000, outputTokens: 1000, tokensPerSecond: 50 },
      }),
    ];

    const actual = computeBenchmarkStats(runs, price);

    expect(actual).toHaveProperty('cost', 0.0045);
  });

  it('excludes the runs with no stats from speed and cost, but not from quality', () => {
    const runs = [
      run({ passed: 10, total: 10 }),
      run({ passed: 0, total: 10, stats: null }),
      run({
        passed: 0,
        total: 10,
        stats: { inputTokens: null, outputTokens: null, tokensPerSecond: null },
      }),
    ];

    const actual = computeBenchmarkStats(runs, price);

    expect(actual).toEqual({ quality: 0.333, speed: 50, cost: 0.003 });
  });

  it('returns null speed and cost when no run has usable stats', () => {
    const runs = [run({ stats: null, timedOut: true })];

    const actual = computeBenchmarkStats(runs, price);

    expect(actual).toEqual({
      quality: 0,
      speed: null,
      cost: null,
      failure: 'every call timed out',
    });
  });

  it('returns a null cost when the model has no static price', () => {
    const actual = computeBenchmarkStats([run()], undefined);

    expect(actual).toHaveProperty('cost', null);
  });
});
