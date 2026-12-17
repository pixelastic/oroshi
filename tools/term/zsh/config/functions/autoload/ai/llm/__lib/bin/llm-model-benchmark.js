import { benchmarkModel } from '../benchmarkModel.js';
import { formatBenchmarkProgress } from '../formatBenchmarkProgress.js';
import { formatBenchmarkSummary } from '../formatBenchmarkSummary.js';

// Number of calls per problem
const ATTEMPTS = 3;
// Time after which a call counts as a failed run. Generous on purpose, as slow
// reasoning Models can think for minutes. To tune after the first batch
const CALL_TIMEOUT_MS = 10 * 60 * 1000;

// Called by the llm-model-benchmark wrapper. The tests redirect the Catalog and
// shorten the timeout with environment variables
const [path] = process.argv.slice(2);
const catalogPath = process.env.LLM_BENCHMARK_CATALOG;
const timeoutMs =
  Number(process.env.LLM_BENCHMARK_TIMEOUT_MS) || CALL_TIMEOUT_MS;

// A terminal shows one line, updated in place. Anything else gets one line per step
const isTerminal = process.stderr.isTTY;
const CLEAR_LINE = '\r\x1b[K';
const onProgress = (event) => {
  const line = formatBenchmarkProgress(path, event);
  process.stderr.write(isTerminal ? `${CLEAR_LINE}${line}` : `${line}\n`);
};
const clearProgress = () => {
  if (isTerminal) {
    process.stderr.write(CLEAR_LINE);
  }
};

try {
  const measures = await benchmarkModel({
    path,
    catalogPath,
    attempts: ATTEMPTS,
    timeoutMs,
    onProgress,
  });
  clearProgress();
  console.log(formatBenchmarkSummary(path, measures));
} catch (error) {
  clearProgress();
  console.error(error.message);
  process.exitCode = 1;
}
