import { _ } from 'golgoth';
import { computeHidden } from '../computeHidden.js';

describe('computeHidden', () => {
  /**
   * Build a catalog entry with its three measured axes
   * @param {string} model - Model identifier
   * @param {number|null} quality - quality.prompt
   * @param {number|null} speed - speed.prompt
   * @param {number|null} price - price.prompt
   * @param {object} [extra] - Fields to override, like providerName or hidden
   * @returns {object} Catalog entry
   */
  function entry(model, quality, speed, price, extra = {}) {
    return {
      providerName: 'groq',
      model,
      price: {
        perMillionTokens: { input: 1, output: 1, cachedInput: null },
        prompt: price,
      },
      speed: { prompt: speed },
      quality: { prompt: quality, commit: 0.5 },
      hidden: false,
      ...extra,
    };
  }

  /**
   * Compute the hidden flag of each model, keyed by model identifier
   * @param {object[]} models - Catalog entries
   * @returns {object} Hidden flag by model identifier
   */
  function hiddenByModel(models) {
    return _.chain(computeHidden(models))
      .keyBy('model')
      .mapValues('hidden')
      .value();
  }

  describe('Hidden', () => {
    it('hides a Model that another Model beats by at least 10% on all three axes', () => {
      const actual = hiddenByModel([
        entry('strong', 110, 110, 90),
        entry('weak', 100, 100, 100),
      ]);

      expect(actual).toEqual({ strong: false, weak: true });
    });

    it('keeps a Model that another Model beats by only 9% on one axis', () => {
      const actual = hiddenByModel([
        entry('strong', 109, 110, 90),
        entry('weak', 100, 100, 100),
      ]);

      expect(actual).toEqual({ strong: false, weak: false });
    });

    it('hides a Model that never answered, with no speed and a quality of zero', () => {
      const actual = hiddenByModel([
        entry('strong', 100, 100, 100),
        entry('failed', 0, null, null),
      ]);

      expect(actual).toEqual({ strong: false, failed: true });
    });

    it('keeps a Model that is better than every other Model on one axis', () => {
      const actual = hiddenByModel([
        entry('fast', 50, 500, 500),
        entry('smart', 500, 50, 500),
        entry('cheap', 50, 50, 5),
        entry('average', 40, 40, 600),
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
          'keeps a Model at least twice as good as the runner-up on one axis, even if another Model beats it on the three axes',
        models: [
          entry('beater', 110, 110, 90),
          entry('subject', 100, 100, 100),
          entry('runnerUp', 50, 100, 100),
        ],
        expected: false,
      },
      {
        title:
          'hides a Model that is only 1.9 times better than the runner-up, when it is beaten on all axes',
        models: [
          entry('beater', 110, 110, 90),
          entry('subject', 100, 100, 100),
          entry('runnerUp', 100 / 1.9, 100, 100),
        ],
        expected: true,
      },
      {
        title: 'treats a runner-up of zero as an infinite advantage',
        models: [
          entry('beater', 110, 110, 90),
          entry('subject', 100, 100, 100),
          entry('runnerUp', 0, 100, 100),
        ],
        expected: false,
      },
      {
        title:
          'does not make a Champion of a Model tied at zero with the runner-up',
        models: [
          entry('beater', 110, 110, 90),
          entry('subject', 0, 100, 100),
          entry('runnerUp', 0, 100, 100),
        ],
        expected: true,
      },
      {
        title: 'keeps a Model at least twice as cheap as the runner-up',
        models: [
          entry('beater', 110, 110, 40),
          entry('subject', 100, 100, 50),
          entry('runnerUp', 100, 100, 100),
        ],
        expected: false,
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
          entry('beater', 200, 200, 50),
          entry('subject', null, 100, 100),
        ],
      },
      {
        title: 'never lets a Model with a null measure hide another Model',
        models: [
          entry('unmeasured', null, 1000, 1),
          entry('subject', 100, 100, 100),
        ],
      },
    ])('$title', ({ models }) => {
      const actual = hiddenByModel(models).subject;

      expect(actual).toEqual(false);
    });
  });

  describe('Catalog', () => {
    it('compares Models across Providers', () => {
      const actual = computeHidden([
        entry('strong', 110, 110, 90, { providerName: 'anthropic' }),
        entry('weak', 100, 100, 100, { providerName: 'together' }),
      ]);

      expect(_.map(actual, 'hidden')).toEqual([false, true]);
    });

    it('clears a previous hidden: true when a new Model changes the ranking', () => {
      const actual = computeHidden([
        entry('former', 110, 110, 90, { hidden: true }),
        entry('current', 100, 100, 100),
      ]);

      expect(_.map(actual, 'hidden')).toEqual([false, true]);
    });

    it('does not change the input object', () => {
      const models = [
        entry('strong', 110, 110, 90),
        entry('weak', 100, 100, 100),
      ];
      const before = _.cloneDeep(models);

      computeHidden(models);

      expect(models).toEqual(before);
    });
  });
});
