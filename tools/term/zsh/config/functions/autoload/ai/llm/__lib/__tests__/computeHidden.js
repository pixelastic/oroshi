import { _ } from 'golgoth';
import { computeHidden } from '../computeHidden.js';

const CURRENT = 'current';
// Reliability that beats the default one of entry() by more than 10%
const RELIABLE = { reliability: { prompt: 1 } };

describe('computeHidden', () => {
  /**
   * Build a catalog entry with its three measured axes
   * @param {string} model - Model identifier
   * @param {number|null} quality - quality.prompt
   * @param {number|null} speed - speed.prompt, in seconds per pass
   * @param {number|null} price - price.prompt
   * @param {object} [extra] - Fields to override, like providerName, hidden, fingerprint or reliability
   * @returns {object} Catalog entry
   */
  function entry(model, quality, speed, price, extra = {}) {
    return {
      providerName: 'groq',
      model,
      reliability: { prompt: 0.5 },
      price: {
        perMillionTokens: { input: 1, output: 1, cachedInput: null },
        prompt: price,
      },
      speed: { prompt: speed },
      quality: { prompt: quality, commit: 0.5 },
      hidden: false,
      fingerprint: CURRENT,
      ...extra,
    };
  }

  /**
   * Compute the hidden flag of each model, keyed by model identifier
   * @param {object[]} models - Catalog entries
   * @returns {object} Hidden flag by model identifier
   */
  function hiddenByModel(models) {
    return _.chain(computeHidden(models, CURRENT))
      .keyBy('model')
      .mapValues('hidden')
      .value();
  }

  describe('Hidden', () => {
    it('hides a Model that another Model beats by at least 10% on all four axes', () => {
      const actual = hiddenByModel([
        entry('strong', 110, 90, 90, { reliability: { prompt: 0.55 } }),
        entry('weak', 100, 100, 100, { reliability: { prompt: 0.5 } }),
      ]);

      expect(actual).toEqual({ strong: false, weak: true });
    });

    it.each([
      {
        title: 'keeps a Model that is only as reliable as the other Model',
        strongReliability: 1,
        weakReliability: 1,
      },
      {
        title:
          'keeps a Model that is more reliable by only 5%, as 1 against 0.95',
        strongReliability: 1,
        weakReliability: 0.95,
      },
    ])('$title', ({ strongReliability, weakReliability }) => {
      const actual = hiddenByModel([
        entry('strong', 110, 90, 90, {
          reliability: { prompt: strongReliability },
        }),
        entry('weak', 100, 100, 100, {
          reliability: { prompt: weakReliability },
        }),
      ]);

      expect(actual).toEqual({ strong: false, weak: false });
    });

    it('keeps a Model cut off on one Problem but good on the others', () => {
      const actual = hiddenByModel([
        entry('cutOff', 100, 100, 100, { reliability: { prompt: 2 / 3 } }),
        entry('other', 100, 100, 100),
      ]);

      expect(actual).toEqual({ cutOff: false, other: false });
    });

    it('keeps a Model that another Model beats by only 9% on one axis', () => {
      const actual = hiddenByModel([
        entry('strong', 109, 90, 90),
        entry('weak', 100, 100, 100),
      ]);

      expect(actual).toEqual({ strong: false, weak: false });
    });

    it('keeps a Model that is slower than the other Model, even if it is better on the other axes', () => {
      const actual = hiddenByModel([
        entry('slow', 200, 200, 50),
        entry('fast', 100, 100, 100),
      ]);

      expect(actual).toEqual({ slow: false, fast: false });
    });

    it('keeps a Model that is better than every other Model on one axis', () => {
      const actual = hiddenByModel([
        entry('fast', 50, 5, 500),
        entry('smart', 500, 50, 500),
        entry('cheap', 50, 50, 5),
        entry('average', 40, 60, 600),
      ]);

      expect(actual).toHaveProperty('fast', false);
      expect(actual).toHaveProperty('smart', false);
      expect(actual).toHaveProperty('cheap', false);
    });
  });

  describe('Champion', () => {
    it.each([
      {
        title:
          'keeps a Model at least twice as good as the runner-up on one axis, even if another Model beats it on the four axes',
        models: [
          entry('beater', 110, 90, 90, RELIABLE),
          entry('subject', 100, 100, 100),
          entry('runnerUp', 50, 100, 100),
        ],
        expected: false,
      },
      {
        title:
          'hides a Model that is only 1.9 times better than the runner-up, when it is beaten on all axes',
        models: [
          entry('beater', 110, 90, 90, RELIABLE),
          entry('subject', 100, 100, 100),
          entry('runnerUp', 100 / 1.9, 100, 100),
        ],
        expected: true,
      },
      {
        title: 'treats a runner-up of zero as an infinite advantage',
        models: [
          entry('beater', 110, 90, 90, RELIABLE),
          entry('subject', 100, 100, 100),
          entry('runnerUp', 0, 100, 100),
        ],
        expected: false,
      },
      {
        title:
          'does not make a Champion of a Model tied at zero with the runner-up',
        models: [
          entry('beater', 110, 90, 90, RELIABLE),
          entry('subject', 0, 100, 100),
          entry('runnerUp', 0, 100, 100),
        ],
        expected: true,
      },
      {
        title: 'keeps a Model at least twice as cheap as the runner-up',
        models: [
          entry('beater', 110, 90, 40, RELIABLE),
          entry('subject', 100, 100, 50),
          entry('runnerUp', 100, 100, 100),
        ],
        expected: false,
      },
      {
        title: 'keeps a Model twice as fast as the next one',
        models: [
          entry('beater', 110, 30, 90, RELIABLE),
          entry('subject', 100, 40, 100),
          entry('runnerUp', 100, 80, 100),
        ],
        expected: false,
      },
      {
        title: 'hides a Model that is only 1.9 times faster than the next one',
        models: [
          entry('beater', 110, 30, 90, RELIABLE),
          entry('subject', 100, 40, 100),
          entry('runnerUp', 100, 40 * 1.9, 100),
        ],
        expected: true,
      },
      {
        title: 'keeps a Model at least twice as reliable as the runner-up',
        models: [
          entry('beater', 110, 90, 90, RELIABLE),
          entry('subject', 100, 100, 100, { reliability: { prompt: 0.5 } }),
          entry('runnerUp', 100, 100, 100, { reliability: { prompt: 0.2 } }),
        ],
        expected: false,
      },
      {
        title:
          'hides a Model that is only 1.9 times as reliable as the runner-up',
        models: [
          entry('beater', 110, 90, 90, RELIABLE),
          entry('subject', 100, 100, 100, { reliability: { prompt: 0.5 } }),
          entry('runnerUp', 100, 100, 100, {
            reliability: { prompt: 0.5 / 1.9 },
          }),
        ],
        expected: true,
      },
    ])('$title', ({ models, expected }) => {
      const actual = hiddenByModel(models).subject;

      expect(actual).toEqual(expected);
    });
  });

  describe('Missing data', () => {
    it.each([
      {
        title: 'never hides a Model with a null measure',
        models: [
          entry('beater', 200, 50, 50, RELIABLE),
          entry('subject', null, 100, 100),
        ],
      },
      {
        title: 'never lets a Model with a null measure hide another Model',
        models: [
          entry('unmeasured', null, 1, 1),
          entry('subject', 100, 100, 100),
        ],
      },
      {
        title: 'never hides a Model with a null reliability',
        models: [
          entry('beater', 200, 50, 50, RELIABLE),
          entry('subject', 100, 100, 100, { reliability: { prompt: null } }),
        ],
      },
      {
        title: 'never lets a Model with a null reliability hide another Model',
        models: [
          entry('unmeasured', 200, 50, 50, { reliability: { prompt: null } }),
          entry('subject', 100, 100, 100),
        ],
      },
    ])('$title', ({ models }) => {
      const actual = hiddenByModel(models).subject;

      expect(actual).toEqual(false);
    });
  });

  describe('Never answered', () => {
    it.each([
      {
        title: 'hides a Model with a reliability of zero',
        models: [
          entry('strong', 100, 100, 100),
          entry('failed', 0, null, null, { reliability: { prompt: 0 } }),
        ],
        expected: { strong: false, failed: true },
      },
      {
        title: 'keeps the flag of one whose fingerprint is stale',
        models: [
          entry('failed', 0, null, null, {
            reliability: { prompt: 0 },
            fingerprint: 'old',
            hidden: false,
          }),
        ],
        expected: { failed: false },
      },
    ])('$title', ({ models, expected }) => {
      const actual = hiddenByModel(models);

      expect(actual).toEqual(expected);
    });
  });

  describe('Kept flags', () => {
    it.each([
      {
        title: 'keeps a hidden Model with a null price and speed hidden',
        subject: entry('subject', 50, null, null, { hidden: true }),
        expected: true,
      },
      {
        title: 'keeps a hidden Model with a stale measure hidden',
        subject: entry('subject', 200, 10, 10, {
          hidden: true,
          fingerprint: 'old',
        }),
        expected: true,
      },
      {
        title: 'keeps a hidden Model with no fingerprint hidden',
        subject: entry('subject', 200, 10, 10, {
          hidden: true,
          fingerprint: undefined,
        }),
        expected: true,
      },
      {
        title: 'keeps a visible Model with a stale measure visible',
        subject: entry('subject', 10, 200, 200, { fingerprint: 'old' }),
        expected: false,
      },
      {
        title:
          'reveals a hidden Model measured with the current fingerprint and not beaten',
        subject: entry('subject', 100, 100, 100, { hidden: true }),
        expected: false,
      },
    ])('$title', ({ subject, expected }) => {
      const actual = hiddenByModel([
        subject,
        entry('other', 100, 100, 100),
      ]).subject;

      expect(actual).toEqual(expected);
    });

    it('does not compare a Model to a Model with a stale measure', () => {
      const actual = hiddenByModel([
        entry('stale', 1000, 1, 1, { fingerprint: 'old' }),
        entry('subject', 100, 100, 100),
      ]);

      expect(actual).toEqual({ stale: false, subject: false });
    });

    it('does not count a Model with a stale measure as a runner-up', () => {
      const actual = hiddenByModel([
        entry('beater', 110, 90, 90, RELIABLE),
        entry('subject', 100, 100, 100),
        entry('stale', 95, 1000, 1000, { fingerprint: 'old' }),
        entry('runnerUp', 40, 100, 100),
      ]);

      expect(actual).toHaveProperty('subject', false);
    });
  });

  describe('Catalog', () => {
    it('compares Models across Providers', () => {
      const actual = computeHidden(
        [
          entry('strong', 110, 90, 90, {
            providerName: 'anthropic',
            ...RELIABLE,
          }),
          entry('weak', 100, 100, 100, { providerName: 'together' }),
        ],
        CURRENT,
      );

      expect(_.map(actual, 'hidden')).toEqual([false, true]);
    });

    it('clears a previous hidden: true when a new Model changes the ranking', () => {
      const actual = computeHidden(
        [
          entry('former', 110, 90, 90, { hidden: true, ...RELIABLE }),
          entry('current', 100, 100, 100),
        ],
        CURRENT,
      );

      expect(_.map(actual, 'hidden')).toEqual([false, true]);
    });

    it('does not change the input object', () => {
      const models = [
        entry('strong', 110, 90, 90, RELIABLE),
        entry('weak', 100, 100, 100),
      ];
      const before = _.cloneDeep(models);

      computeHidden(models, CURRENT);

      expect(models).toEqual(before);
    });
  });
});
