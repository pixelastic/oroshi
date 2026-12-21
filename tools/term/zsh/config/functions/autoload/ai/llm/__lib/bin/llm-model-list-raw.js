import { _ } from 'golgoth';
import { ATTEMPTS } from '../attempts.js';
import { computeBenchmarkFingerprint } from '../computeBenchmarkFingerprint.js';
import { listModels } from '../listModels.js';
import { loadConfig } from '../loadConfig.js';
import { loadModels } from '../loadModels.js';

// Called by the llm-model-list-raw wrapper. One line per alias, with the fields
// alias▮provider▮protocol▮model▮vendor▮priceIn▮priceOut▮quality▮speed▮stale
// An empty field stands for null. Without --all, the models flagged hidden in the
// catalog stay out
try {
  // The tests redirect the Catalog with an environment variable
  const catalog = await loadModels(process.env.LLM_BENCHMARK_CATALOG);
  const fingerprint = await computeBenchmarkFingerprint({
    attempts: ATTEMPTS,
  });
  const rows = listModels(await loadConfig(), catalog, {
    all: process.argv.includes('--all'),
    fingerprint,
  });
  _.each(rows, (row) => {
    const { alias, providerName, protocol, model, vendor } = row;
    const fields = [
      alias,
      providerName,
      protocol,
      model,
      vendor,
      row.price?.perMillionTokens.input,
      row.price?.perMillionTokens.output,
      row.quality?.prompt,
      row.speed?.prompt,
      row.stale,
    ];
    console.log(
      _.chain(fields)
        .map((field) => field ?? '')
        .join('▮')
        .value(),
    );
  });
} catch (error) {
  console.error(error.message);
  process.exitCode = 1;
}
