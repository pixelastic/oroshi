import { computeBenchmarkStats } from '../computeBenchmarkStats.js';

describe('computeBenchmarkStats', () => {
  const price = { perMillionTokens: { input: 1, output: 4 } };
  // 1000 x 1 + 500 x 4 = 3000 per million tokens, so $0.003 and 2 seconds
  const run = (overrides) => ({
    problem: 'json',
    passed: 5,
    total: 10,
    timedOut: false,
    stats: {
      inputTokens: 1000,
      outputTokens: 500,
      durationMs: 2000,
    },
    ...overrides,
  });
  const stats = (inputTokens, outputTokens, durationMs) => ({
    inputTokens,
    outputTokens,
    durationMs,
  });

  describe('with a call cut off at the token limit', () => {
    // 1000 x 1 + 1500 x 4 = 7000 per million tokens, so $0.007 and 4 seconds
    const cutOff = (overrides) =>
      run({
        passed: 0,
        total: 10,
        truncated: true,
        stats: stats(1000, 1500, 4000),
        ...overrides,
      });

    it('keeps the quality of the other problems', () => {
      const actual = computeBenchmarkStats(
        [
          run({ problem: 'json', passed: 10, total: 10 }),
          cutOff({ problem: 'json' }),
          run({ problem: 'sort', passed: 10, total: 10 }),
        ],
        price,
      );

      // json: a mean of 3 seconds and $0.005, sort: 2 seconds and $0.003
      expect(actual).toEqual({
        quality: 0.667,
        reliability: 0.667,
        speed: 5,
        cost: 0.008,
      });
    });

    it('lowers the quality of a Model cut off on a whole problem', () => {
      const withoutCutOff = computeBenchmarkStats(
        [
          run({ problem: 'json', passed: 10, total: 10 }),
          run({ problem: 'sort', passed: 10, total: 10 }),
        ],
        price,
      );

      const actual = computeBenchmarkStats(
        [
          run({ problem: 'json', passed: 10, total: 10 }),
          cutOff({ problem: 'sort' }),
          cutOff({ problem: 'sort' }),
        ],
        price,
      );

      expect(withoutCutOff).toHaveProperty('quality', 1);
      expect(actual).toHaveProperty('quality', 0.333);
    });

    it.each([
      // A mean of $0.003 and $0.007
      { measure: 'cost', expected: 0.005 },
      // A mean of 2 and 4 seconds
      { measure: 'speed', expected: 3 },
    ])('counts the cut-off calls in the $measure', ({ measure, expected }) => {
      const actual = computeBenchmarkStats(
        [run({ problem: 'json' }), cutOff({ problem: 'json' })],
        price,
      );

      expect(actual).toHaveProperty(measure, expected);
    });

    it('keeps the timed out calls out of cost and speed', () => {
      const actual = computeBenchmarkStats(
        [
          cutOff({ problem: 'json' }),
          run({ problem: 'json', timedOut: true, stats: null }),
        ],
        price,
      );

      expect(actual).toEqual({
        quality: 0,
        reliability: 0,
        speed: 4,
        cost: 0.007,
      });
    });

    it('has measures even when every call is cut off', () => {
      const actual = computeBenchmarkStats([cutOff(), cutOff()], price);

      expect(actual).toEqual({
        quality: 0,
        reliability: 0,
        speed: 4,
        cost: 0.007,
      });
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

  describe('cost of a pass', () => {
    it.each([
      {
        title: 'sums, over the problems, the mean cost of the attempts',
        runs: [
          // $0.003 and $0.006, so a mean of $0.0045
          run({ problem: 'json' }),
          run({ problem: 'json', stats: stats(2000, 1000, 2000) }),
          // $0.001
          run({ problem: 'sort', stats: stats(1000, 0, 2000) }),
        ],
        expected: 0.0055,
      },
      {
        title: 'skips the timed out attempts in the mean',
        runs: [
          run({ problem: 'json' }),
          run({ problem: 'json', timedOut: true, stats: null }),
        ],
        expected: 0.003,
      },
    ])('$title', ({ runs, expected }) => {
      const actual = computeBenchmarkStats(runs, price);

      expect(actual).toHaveProperty('cost', expected);
    });

    it('does not change with the number of attempts', () => {
      const attempts = (count) =>
        ['json', 'sort'].flatMap((problem) =>
          Array.from({ length: count }, () => run({ problem })),
        );

      const actual = computeBenchmarkStats(attempts(3), price);
      const expected = computeBenchmarkStats(attempts(1), price);

      expect(actual).toHaveProperty('cost', 0.006);
      expect(actual).toHaveProperty('cost', expected.cost);
    });

    it('returns a null cost when the model has no static price', () => {
      const actual = computeBenchmarkStats([run()], undefined);

      expect(actual).toHaveProperty('cost', null);
    });
  });

  describe('duration of a pass', () => {
    it.each([
      {
        title: 'sums, over the problems, the mean duration in seconds',
        runs: [
          // A mean of 3 seconds
          run({ problem: 'json', stats: stats(1, 1, 2000) }),
          run({ problem: 'json', stats: stats(1, 1, 4000) }),
          // 1.5 seconds
          run({ problem: 'sort', stats: stats(1, 1, 1500) }),
        ],
        expected: 4.5,
      },
      {
        title: 'uses the mean, not the median',
        runs: [
          run({ stats: stats(1, 1, 1000) }),
          run({ stats: stats(1, 1, 1000) }),
          run({ stats: stats(1, 1, 7000) }),
        ],
        expected: 3,
      },
      {
        title: 'skips the timed out attempts in the mean',
        runs: [
          run({ stats: stats(1, 1, 2000) }),
          run({ timedOut: true, stats: null }),
        ],
        expected: 2,
      },
    ])('$title', ({ runs, expected }) => {
      const actual = computeBenchmarkStats(runs, price);

      expect(actual).toHaveProperty('speed', expected);
    });

    it('is null when no call has a duration', () => {
      const runs = [
        run({ stats: null }),
        run({ stats: stats(null, null, null) }),
      ];

      const actual = computeBenchmarkStats(runs, price);

      expect(actual).toEqual({
        quality: 0.5,
        reliability: 1,
        speed: null,
        cost: null,
      });
    });
  });

  it('excludes the runs with no stats from speed and cost, but not from quality', () => {
    const runs = [
      run({ passed: 10, total: 10 }),
      run({ passed: 0, total: 10, stats: null }),
      run({
        passed: 0,
        total: 10,
        stats: { inputTokens: null, outputTokens: null, durationMs: null },
      }),
    ];

    const actual = computeBenchmarkStats(runs, price);

    expect(actual).toEqual({
      quality: 0.333,
      reliability: 1,
      speed: 2,
      cost: 0.003,
    });
  });

  describe('reliability', () => {
    it.each([
      {
        title: 'is 1 when no call is cut off or timed out',
        runs: [run(), run({ problem: 'sort' })],
        expected: 1,
      },
      {
        title: 'drops with a cut-off call',
        runs: [
          run(),
          run(),
          run(),
          run({ truncated: true, passed: 0, stats: stats(1000, 1500, 4000) }),
        ],
        expected: 0.75,
      },
      {
        title: 'drops with a timed out call',
        runs: [run(), run({ timedOut: true, stats: null }), run()],
        expected: 0.667,
      },
      {
        title: 'counts a call both cut off and timed out once',
        runs: [run(), run({ timedOut: true, truncated: true, stats: null })],
        expected: 0.5,
      },
      {
        title: 'is 0 for a Model with no run',
        runs: [],
        expected: 0,
      },
    ])('$title', ({ runs, expected }) => {
      const actual = computeBenchmarkStats(runs, price);

      expect(actual).toHaveProperty('reliability', expected);
    });
  });

  it('returns a failure with null speed and cost when every call timed out', () => {
    const runs = [run({ stats: null, timedOut: true })];

    const actual = computeBenchmarkStats(runs, price);

    expect(actual).toEqual({
      quality: 0,
      reliability: 0,
      speed: null,
      cost: null,
      failure: 'every call timed out',
    });
  });
});
