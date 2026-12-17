import { formatBenchmarkProgress } from '../__lib/formatBenchmarkProgress.js';

describe('formatBenchmarkProgress', () => {
  const path = 'together/xxx';

  it.each([
    {
      title: 'a call',
      event: {
        phase: 'call',
        step: 7,
        steps: 12,
        problemNumber: 3,
        attempt: 1,
        elapsedMs: 192000,
        cost: 0.004,
      },
      expected: '[ 7/12 ] together/xxx · problem 3 · attempt 1 · 3m12 · $0.004',
    },
    {
      title: 'a call in the first minute',
      event: {
        phase: 'call',
        step: 1,
        steps: 3,
        problemNumber: 1,
        attempt: 1,
        elapsedMs: 5400,
        cost: 0,
      },
      expected: '[ 1/3 ] together/xxx · problem 1 · attempt 1 · 0m05 · $0.000',
    },
    {
      title: 'the scoring',
      event: { phase: 'score', steps: 12, elapsedMs: 600000, cost: 0.0123 },
      expected: '[ 12/12 ] together/xxx · scoring the answers · 10m00 · $0.012',
    },
  ])('formats $title', ({ event, expected }) => {
    const actual = formatBenchmarkProgress(path, event);

    expect(actual).toEqual(expected);
  });
});
