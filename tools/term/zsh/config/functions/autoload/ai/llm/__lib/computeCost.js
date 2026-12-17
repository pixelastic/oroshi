import { _ } from 'golgoth';

/**
 * Compute the cost of a call from the token counts and the catalog price
 * @param {object} options - Options
 * @param {number|null} options.inputTokens - Tokens sent
 * @param {number|null} options.outputTokens - Tokens received
 * @param {object} [options.price] - Catalog price, in dollars per million tokens
 * @returns {number|null} Cost in dollars, null when the price or a count is unknown
 */
export function computeCost({ inputTokens, outputTokens, price }) {
  if (!price || !_.isFinite(inputTokens) || !_.isFinite(outputTokens)) {
    return null;
  }
  return (inputTokens * price.input + outputTokens * price.output) / 1e6;
}
