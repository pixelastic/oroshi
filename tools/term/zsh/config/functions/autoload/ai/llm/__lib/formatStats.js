/**
 * Format the stats of a call as one line
 * @param {object} stats - Stats of the call
 * @param {string} stats.model - Model identifier, as sent to the provider
 * @param {number} stats.durationMs - Duration of the request
 * @param {number|null} stats.inputTokens - Tokens sent
 * @param {number|null} stats.outputTokens - Tokens received
 * @param {number|null} stats.cost - Cost in dollars
 * @returns {string} The line
 */
export function formatStats({
  model,
  durationMs,
  inputTokens,
  outputTokens,
  cost,
}) {
  const parts = [model, `${(durationMs / 1000).toFixed(2)}s`];
  if (inputTokens !== null && outputTokens !== null) {
    parts.push(`${inputTokens} in / ${outputTokens} out tokens`);
    if (durationMs > 0) {
      const speed = Math.round(outputTokens / (durationMs / 1000));
      parts.push(`${speed} tok/s`);
    }
  }
  if (cost !== null) {
    parts.push(`$${cost.toFixed(cost < 0.01 ? 6 : 4)}`);
  }
  return parts.join(' · ');
}
