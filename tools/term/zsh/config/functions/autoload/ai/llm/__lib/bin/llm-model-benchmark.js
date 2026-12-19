import { benchmarkModel } from '../benchmarkModel.js';
import { formatBenchmarkProgress } from '../formatBenchmarkProgress.js';
import { formatBenchmarkSummary } from '../formatBenchmarkSummary.js';
import { runBenchmarkCommand } from '../runBenchmarkCommand.js';

// Number of calls per problem
const ATTEMPTS = 3;
// Time after which a call counts as a failed run. Generous on purpose, as slow
// reasoning Models can think for minutes. To tune after the first batch
const CALL_TIMEOUT_MS = 10 * 60 * 1000;

// Called by the llm-model-benchmark wrapper
const [path] = process.argv.slice(2);

await runBenchmarkCommand({
  path,
  defaultTimeoutMs: CALL_TIMEOUT_MS,
  run: (options) => benchmarkModel({ path, attempts: ATTEMPTS, ...options }),
  formatProgress: formatBenchmarkProgress,
  formatSummary: formatBenchmarkSummary,
});
