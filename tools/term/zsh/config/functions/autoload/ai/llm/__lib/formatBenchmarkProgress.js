/**
 * Format the progress of a benchmark as one line
 * @param {string} path - Full path of the Model
 * @param {object} event - Progress, as sent by runBenchmark
 * @returns {string} The line
 */
export function formatBenchmarkProgress(path, event) {
  const { phase, step, steps, problemNumber, attempt, elapsedMs, cost } = event;
  const minutes = Math.floor(elapsedMs / 60000);
  const seconds = String(Math.floor((elapsedMs % 60000) / 1000)).padStart(
    2,
    '0',
  );
  const position = `[ ${phase === 'score' ? steps : step}/${steps} ] ${path}`;
  const detail =
    phase === 'score'
      ? ['scoring the answers']
      : [`problem ${problemNumber}`, `attempt ${attempt}`];
  return [
    position,
    ...detail,
    `${minutes}m${seconds}`,
    `$${cost.toFixed(3)}`,
  ].join(' · ');
}
