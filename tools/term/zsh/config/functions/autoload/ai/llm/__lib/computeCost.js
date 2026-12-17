import { _ } from 'golgoth';

/**
 * Compute the cost of a call from the token counts and the catalog price
 * @param {object} options - Options
 * @param {number|null} options.inputTokens - Tokens sent
 * @param {number|null} options.outputTokens - Tokens received
 * @param {object} [options.price] - Catalog price, with its perMillionTokens in dollars
 * @returns {number|null} Cost in dollars, null when the price or a count is unknown
 */
export function computeCost({ inputTokens, outputTokens, price }) {
  const perMillionTokens = price?.perMillionTokens;
  if (
    !perMillionTokens ||
    !_.isFinite(inputTokens) ||
    !_.isFinite(outputTokens)
  ) {
    return null;
  }
  const { input, output } = perMillionTokens;
  return (inputTokens * input + outputTokens * output) / 1e6;
}
