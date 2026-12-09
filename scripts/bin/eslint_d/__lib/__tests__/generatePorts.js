import { _ } from 'golgoth';
import { generatePorts } from '../generatePorts.js';

describe('generatePorts', () => {
  const range = { min: 40000, max: 40999 };

  it('generates every port of the range exactly once', () => {
    const actual = Array.from(generatePorts({ seed: '/projects/a', ...range }));

    expect(actual).toHaveLength(1000);
    expect(_.uniq(actual)).toHaveLength(1000);
    expect(Math.min(...actual)).toBe(40000);
    expect(Math.max(...actual)).toBe(40999);
  });

  it('generates the same order for the same seed', () => {
    const actual = Array.from(generatePorts({ seed: '/projects/a', ...range }));
    const expected = Array.from(
      generatePorts({ seed: '/projects/a', ...range }),
    );

    expect(actual).toEqual(expected);
  });

  it('wraps around the range after the first port', () => {
    const actual = Array.from(generatePorts({ seed: '/projects/a', ...range }));

    // Each port follows the previous one, back to min after max
    const steps = actual.map((port, index) => {
      const next = actual[(index + 1) % actual.length];
      return next === port + 1 || (port === 40999 && next === 40000);
    });
    expect(steps.every(Boolean)).toBe(true);
  });

  it('starts at a different port for different seeds', () => {
    const seeds = Array.from({ length: 50 }, (_value, index) => {
      return `/projects/${index}`;
    });

    const starts = _.uniq(
      seeds.map((seed) => generatePorts({ seed, ...range }).next().value),
    );

    // 50 seeds on 1000 ports: a good hash spreads them nearly all apart
    expect(starts.length).toBeGreaterThan(45);
  });

  it('spreads the first ports over the whole range', () => {
    const seeds = Array.from({ length: 1000 }, (_value, index) => {
      return `/projects/${index}`;
    });

    const starts = seeds.map(
      (seed) => generatePorts({ seed, ...range }).next().value,
    );

    // Each quarter of the range receives roughly a quarter of the seeds
    const quarters = [40000, 40250, 40500, 40750].map((from) => {
      return starts.filter((port) => port >= from && port < from + 250).length;
    });
    expect(quarters.every((count) => count > 200 && count < 300)).toBe(true);
  });

  it('handles a range of one port', () => {
    const actual = Array.from(
      generatePorts({ seed: '/projects/a', min: 5000, max: 5000 }),
    );

    expect(actual).toEqual([5000]);
  });
});
