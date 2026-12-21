import { ATTEMPTS } from '../attempts.js';
import { benchmarkModel } from '../benchmarkModel.js';
import { formatBenchmarkProgress } from '../formatBenchmarkProgress.js';
import { formatBenchmarkSummary } from '../formatBenchmarkSummary.js';
import { recomputeModel } from '../recomputeModel.js';
import { runBenchmarkCommand } from '../runBenchmarkCommand.js';

// Time after which a call counts as a failed run. Generous on purpose, as slow
// reasoning Models can think for minutes. To tune after the first batch
const CALL_TIMEOUT_MS = 10 * 60 * 1000;

// Called by the llm-model-benchmark wrapper
const args = process.argv.slice(2);
const isRecompute = args.includes('--recompute');
const [path] = args.filter((arg) => arg !== '--recompute');

// A recompute makes no call, so it has no progress
const run = isRecompute
  ? ({ catalogPath }) => recomputeModel({ path, catalogPath })
  : (options) => benchmarkModel({ path, attempts: ATTEMPTS, ...options });

await runBenchmarkCommand({
  path,
  defaultTimeoutMs: CALL_TIMEOUT_MS,
  run,
  formatProgress: formatBenchmarkProgress,
  formatSummary: formatBenchmarkSummary,
});
