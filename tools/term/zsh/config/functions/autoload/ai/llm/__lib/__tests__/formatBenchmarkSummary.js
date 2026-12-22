import { formatBenchmarkSummary } from '../formatBenchmarkSummary.js';

describe('formatBenchmarkSummary', () => {
  it.each([
    {
      title: 'all measures',
      measures: {
        quality: 0.833,
        reliability: 0.95,
        speed: 54.4,
        cost: 0.0012,
      },
      expected: 'together/xxx · 83.3% passed · 95% reliable · 54.4s · $0.0012',
    },
    {
      title: 'a duration of a minute or more',
      measures: { quality: 1, reliability: 1, speed: 90, cost: 0.5 },
      expected: 'together/xxx · 100% passed · 100% reliable · 1m30s · $0.5000',
    },
    {
      title: 'a failure',
      measures: {
        quality: 0,
        reliability: 0,
        speed: null,
        cost: null,
        failure: 'every call timed out',
      },
      expected:
        'together/xxx · 0% passed · 0% reliable · n/a · n/a · every call timed out',
    },
    {
      title: 'a missing speed and cost',
      measures: { quality: 0, reliability: 0.5, speed: null, cost: null },
      expected: 'together/xxx · 0% passed · 50% reliable · n/a · n/a',
    },
  ])('formats $title', ({ measures, expected }) => {
    const actual = formatBenchmarkSummary('together/xxx', measures);

    expect(actual).toEqual(expected);
  });
});
