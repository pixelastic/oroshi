/**
 * Format the progress of a commit benchmark as one line
 * @param {string} path - Full path of the Model
 * @param {object} event - Progress, as sent by benchmarkCommit
 * @param {number} event.done - Fixtures done
 * @param {number} event.total - Number of fixtures
 * @param {number} event.wins - Running wins
 * @param {number} event.ties - Running ties
 * @param {number} event.losses - Running losses
 * @param {number} event.cost - Running cost of the judge in dollars
 * @returns {string} The line
 */
export function formatCommitProgress(
  path,
  { done, total, wins, ties, losses, cost },
) {
  return [
    `[ ${done}/${total} ] ${path}`,
    `wins ${wins}`,
    `ties ${ties}`,
    `losses ${losses}`,
    `$${cost.toFixed(3)}`,
  ].join(' · ');
}
