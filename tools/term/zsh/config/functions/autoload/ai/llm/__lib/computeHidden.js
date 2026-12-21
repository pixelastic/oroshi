import { _ } from 'golgoth';

export let __;

// The commit quality is not an axis: it is never read here
const AXES = [
  { path: 'quality.prompt', higherIsBetter: true },
  { path: 'speed.prompt', higherIsBetter: false },
  { path: 'price.prompt', higherIsBetter: false },
];

// A Model beats another when it is at least 10% better on every axis
const BEAT_RATIO = 1.1;
// A Champion is at least twice as good as the next Model below it on one axis
const CHAMPION_RATIO = 2;
// Absorbs the rounding error of divisions like 0.33 / 0.3
const EPSILON = 1e-9;

/**
 * Compute the hidden flag of every Model of the Catalog, from the Pareto rule
 * A Model that is not measured, or measured with another fingerprint, is left out of the
 * comparison and keeps its hidden flag, unless it never answered on the current benchmark
 * @param {object[]} models - Catalog entries of all Providers, as read by loadModels
 * @param {string} fingerprint - Fingerprint of the current benchmark
 * @returns {object[]} Copies of the entries, with hidden true for each Loser
 */
export function computeHidden(models, fingerprint) {
  const measured = _.filter(models, (model) =>
    __.isMeasuredWith(model, fingerprint),
  );

  return _.map(models, (model) => {
    if (model.fingerprint === fingerprint && __.hasNeverAnswered(model)) {
      return { ...model, hidden: true };
    }
    if (!_.includes(measured, model)) {
      return { ...model };
    }
    const isLoser =
      _.some(measured, (other) => __.beats(other, model)) &&
      !__.isChampion(model, measured);
    return { ...model, hidden: isLoser };
  });
}

__ = {
  /**
   * Check that a Model scored zero and has no speed, as when its replies are cut off or time out
   * @param {object} model - Catalog entry
   * @returns {boolean} True when the Model never gave an answer
   */
  hasNeverAnswered(model) {
    return (
      _.get(model, 'quality.prompt') === 0 &&
      _.get(model, 'speed.prompt') === null
    );
  },
  /**
   * Check that a Model is measured on all three axes by the current benchmark
   * @param {object} model - Catalog entry
   * @param {string} fingerprint - Fingerprint of the current benchmark
   * @returns {boolean} False when an axis is null, or when the fingerprint is absent or differs
   */
  isMeasuredWith(model, fingerprint) {
    return __.isMeasured(model) && model.fingerprint === fingerprint;
  },
  /**
   * Check that a Model has a value on all three axes
   * @param {object} model - Catalog entry
   * @returns {boolean} False when an axis is null
   */
  isMeasured(model) {
    return _.every(AXES, ({ path }) =>
      _.chain(model).get(path).isFinite().value(),
    );
  },
  /**
   * Count how many times a value is better than another on an axis
   * Two zeros tie (1). A zero reference is infinitely worse than a positive
   * score, and infinitely better than a positive price
   * @param {object} axis - One of AXES
   * @param {boolean} axis.higherIsBetter - Direction of the axis
   * @param {number} value - Value to rate
   * @param {number} reference - Value to compare to
   * @returns {number} 1 for a tie, above 1 when value is better, below 1 when worse
   */
  advantage(axis, value, reference) {
    const [better, worse] = axis.higherIsBetter
      ? [value, reference]
      : [reference, value];
    if (worse === 0) {
      return better === 0 ? 1 : Infinity;
    }
    return better / worse;
  },
  /**
   * Check that a Model is at least 10% better than another on all three axes
   * @param {object} model - Catalog entry that may beat
   * @param {object} other - Catalog entry that may be beaten
   * @returns {boolean} Whether it beats, always false for an unmeasured Model
   */
  beats(model, other) {
    return (
      __.isMeasured(model) &&
      __.isMeasured(other) &&
      _.every(
        AXES,
        (axis) =>
          __.advantage(
            axis,
            _.get(model, axis.path),
            _.get(other, axis.path),
          ) >=
          BEAT_RATIO - EPSILON,
      )
    );
  },
  /**
   * Check that a Model is a Champion on at least one axis
   * @param {object} model - Catalog entry
   * @param {object[]} models - Measured catalog entries of all Providers
   * @returns {boolean} True when it is a Champion
   */
  isChampion(model, models) {
    const others = _.without(models, model);
    return _.some(AXES, (axis) => __.isChampionOn(axis, model, others));
  },
  /**
   * Check that a Model is twice as good as the next best Model below it on an axis
   * The next best Model is the best of the others that are not better. A tie
   * counts as not better, so the Model has no advantage. With no Model below
   * it, there is no runner-up and no Champion
   * @param {object} axis - One of AXES
   * @param {object} model - Catalog entry
   * @param {object[]} others - The other catalog entries
   * @returns {boolean} True when it is a Champion on this axis
   */
  isChampionOn(axis, model, others) {
    const value = _.get(model, axis.path);
    if (!_.isFinite(value)) {
      return false;
    }
    const advantages = _.chain(others)
      .map((other) => _.get(other, axis.path))
      .filter(_.isFinite)
      .map((reference) => __.advantage(axis, value, reference))
      .filter((advantage) => advantage >= 1)
      .value();
    return (
      !_.isEmpty(advantages) && _.min(advantages) >= CHAMPION_RATIO - EPSILON
    );
  },
};
