import { benchmarkCommit } from '../benchmarkCommit.js';
import { formatCommitProgress } from '../formatCommitProgress.js';
import { formatCommitSummary } from '../formatCommitSummary.js';

// Time after which a call of the Model counts as failed. A commit message is
// short, but slow reasoning Models can think for minutes. To tune after the
// first batch
const CALL_TIMEOUT_MS = 10 * 60 * 1000;

// Called by the llm-model-benchmark-commit wrapper. The tests redirect the
// Catalog and shorten the timeout with environment variables
const [path] = process.argv.slice(2);
const catalogPath = process.env.LLM_BENCHMARK_CATALOG;
const timeoutMs =
  Number(process.env.LLM_BENCHMARK_TIMEOUT_MS) || CALL_TIMEOUT_MS;

// A terminal shows one line, updated in place. Anything else gets one line per step
const isTerminal = process.stderr.isTTY;
const CLEAR_LINE = '\r\x1b[K';
const onProgress = (event) => {
  const line = formatCommitProgress(path, event);
  process.stderr.write(isTerminal ? `${CLEAR_LINE}${line}` : `${line}\n`);
};
const clearProgress = () => {
  if (isTerminal) {
    process.stderr.write(CLEAR_LINE);
  }
};

try {
  const result = await benchmarkCommit({
    path,
    catalogPath,
    timeoutMs,
    onProgress,
  });
  clearProgress();
  console.log(formatCommitSummary(path, result));
} catch (error) {
  clearProgress();
  console.error(error.message);
  process.exitCode = 1;
}
