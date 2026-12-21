// A terminal shows one line, updated in place. Anything else gets one line per step
const CLEAR_LINE = '\r\x1b[K';

/**
 * Run a benchmark from a command line, showing its progress and its summary
 * Failures print their message and set the exit code
 * @param {object} options - Options
 * @param {string} options.path - Full path of the Model
 * @param {number} options.defaultTimeoutMs - Time after which a call counts as failed, unless LLM_BENCHMARK_TIMEOUT_MS says otherwise
 * @param {Function} options.run - Called with catalogPath, timeoutMs and onProgress, returns the result of the benchmark
 * @param {Function} options.formatProgress - Called with the path and a progress event, returns a line
 * @param {Function} options.formatSummary - Called with the path and the result, returns the summary
 * @returns {Promise<void>}
 */
export async function runBenchmarkCommand({
  path,
  defaultTimeoutMs,
  run,
  formatProgress,
  formatSummary,
}) {
  // The tests redirect the Catalog and shorten the timeout with environment variables
  const catalogPath = process.env.LLM_BENCHMARK_CATALOG;
  const timeoutMs =
    Number(process.env.LLM_BENCHMARK_TIMEOUT_MS) || defaultTimeoutMs;

  const isTerminal = process.stderr.isTTY;
  // The progress line is erased on failure, so we keep it to name the failed call
  let lastLine = '';
  const onProgress = (event) => {
    const line = formatProgress(path, event);
    lastLine = line;
    process.stderr.write(isTerminal ? `${CLEAR_LINE}${line}` : `${line}\n`);
  };
  const clearProgress = () => {
    if (isTerminal) {
      process.stderr.write(CLEAR_LINE);
    }
  };

  try {
    const result = await run({ catalogPath, timeoutMs, onProgress });
    clearProgress();
    console.log(formatSummary(path, result));
  } catch (error) {
    clearProgress();
    if (lastLine) {
      console.error(`Failed on ${lastLine}`);
    }
    console.error(error.message);
    process.exitCode = 1;
  }
}
