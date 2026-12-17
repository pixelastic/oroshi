import { _ } from 'golgoth';

export let __;

// Number of models that rank in each dimension
const TOP_COUNT = 5;

// Dimensions to rank, with the best value first
const DIMENSIONS = [
  { getValue: (row) => row.price?.input, direction: 'asc' },
  { getValue: (row) => row.price?.output, direction: 'asc' },
  { getValue: (row) => row.quality, direction: 'desc' },
  { getValue: (row) => row.speed, direction: 'desc' },
];

/**
 * Keep only the rows of the models that rank in the top of a dimension
 * @param {object[]} rows - Rows, as returned by listModels
 * @returns {object[]} The rows whose model ranks in the top 5 of the input price, output price (cheapest first), quality or speed (highest first). A tie with the 5th value ranks too, and a missing value never does. All the aliases of a ranked model stay
 */
export function filterTopModels(rows) {
  const models = _.uniqBy(rows, (row) => __.getModelKey(row));
  const topKeys = _.chain(DIMENSIONS)
    .flatMap((dimension) => __.rankDimension(models, dimension))
    .uniq()
    .value();
  return _.filter(rows, (row) => _.includes(topKeys, __.getModelKey(row)));
}

__ = {
  /**
   * Identify the model of a row, whichever alias points to it
   * @param {object} row - Row, as returned by listModels
   * @returns {string} Provider and model
   */
  getModelKey(row) {
    return `${row.providerName}/${row.model}`;
  },
  /**
   * Find the models that rank in the top of one dimension
   * @param {object[]} models - One row per model
   * @param {object} dimension - Dimension to rank, with its getValue function and asc or desc direction
   * @returns {string[]} Model keys
   */
  rankDimension(models, dimension) {
    const { getValue, direction } = dimension;
    const scored = _.filter(models, (model) => _.isNumber(getValue(model)));
    if (_.isEmpty(scored)) {
      return [];
    }
    // Fewer models than the top: all of them rank
    const ranked = _.orderBy(scored, getValue, direction);
    const threshold = getValue(ranked[TOP_COUNT - 1] ?? _.last(ranked));
    return _.chain(scored)
      .filter((model) =>
        direction === 'asc'
          ? getValue(model) <= threshold
          : getValue(model) >= threshold,
      )
      .map((model) => __.getModelKey(model))
      .value();
  },
};
