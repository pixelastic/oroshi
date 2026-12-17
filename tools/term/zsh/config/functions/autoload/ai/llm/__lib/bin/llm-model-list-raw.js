import { _ } from 'golgoth';
import { listModels } from '../listModels.js';
import { loadConfig } from '../loadConfig.js';
import { loadModels } from '../loadModels.js';

// Called by the llm-model-list-raw wrapper. One line per alias, with the fields
// alias▮provider▮protocol▮model▮vendor▮priceIn▮priceOut▮quality▮speed
// An empty field stands for null. Without --all, the models flagged hidden in the
// catalog stay out
try {
  const rows = listModels(await loadConfig(), await loadModels(), {
    all: process.argv.includes('--all'),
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
