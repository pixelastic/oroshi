/**
 * Format the result of a commit benchmark as one line
 * @param {string} path - Full path of the Model
 * @param {object} result - Result, as returned by benchmarkCommit
 * @param {number} result.wins - Fixtures won
 * @param {number} result.ties - Fixtures tied
 * @param {number} result.losses - Fixtures lost
 * @param {number} result.score - Commit score, from -1 to 1
 * @param {number} result.cost - Total cost of the judge in dollars
 * @returns {string} The line
 */
export function formatCommitSummary(path, { wins, ties, losses, score, cost }) {
  return [
    path,
    `wins ${wins}`,
    `ties ${ties}`,
    `losses ${losses}`,
    `score ${score}`,
    `judge $${cost.toFixed(4)}`,
  ].join(' · ');
}
