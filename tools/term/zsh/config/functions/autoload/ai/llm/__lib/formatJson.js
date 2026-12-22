import { _ } from 'golgoth';

/**
 * Format the reply of a call as one JSON object
 * @param {object} options - Options
 * @param {string} options.text - Reply text
 * @param {object} options.stats - Stats of the call, as returned by llmPromptWithStats
 * @param {boolean} options.withStats - Add the stats to the object
 * @param {boolean} [options.truncated] - The reply was cut off at the token limit, printed with the stats
 * @returns {string} The JSON object
 */
export function formatJson({ text, stats, withStats, truncated = false }) {
  if (!withStats) {
    return JSON.stringify({ response: text });
  }

  const { model, durationMs, inputTokens, outputTokens, cost } = stats;
  const hasSpeed = outputTokens !== null && durationMs > 0;
  const tokensPerSecond = hasSpeed
    ? _.round(outputTokens / (durationMs / 1000), 2)
    : null;

  return JSON.stringify({
    response: text,
    truncated,
    stats: {
      model,
      durationMs: Math.round(durationMs),
      inputTokens,
      outputTokens,
      tokensPerSecond,
      cost,
    },
  });
}
