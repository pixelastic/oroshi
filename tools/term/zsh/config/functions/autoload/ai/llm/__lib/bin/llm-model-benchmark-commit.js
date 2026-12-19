import { benchmarkCommit } from '../benchmarkCommit.js';
import { formatCommitProgress } from '../formatCommitProgress.js';
import { formatCommitSummary } from '../formatCommitSummary.js';
import { runBenchmarkCommand } from '../runBenchmarkCommand.js';

// Time after which a call of the Model counts as failed. A commit message is
// short, but slow reasoning Models can think for minutes. To tune after the
// first batch
const CALL_TIMEOUT_MS = 10 * 60 * 1000;

// Called by the llm-model-benchmark-commit wrapper
const [path] = process.argv.slice(2);

await runBenchmarkCommand({
  path,
  defaultTimeoutMs: CALL_TIMEOUT_MS,
  run: (options) => benchmarkCommit({ path, ...options }),
  formatProgress: formatCommitProgress,
  formatSummary: formatCommitSummary,
});
