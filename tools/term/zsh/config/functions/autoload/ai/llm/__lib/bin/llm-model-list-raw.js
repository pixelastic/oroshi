import { _ } from 'golgoth';
import { filterTopModels } from '../filterTopModels.js';
import { listModels } from '../listModels.js';
import { loadConfig } from '../loadConfig.js';
import { loadModels } from '../loadModels.js';

// Called by the llm-model-list-raw wrapper. One line per alias, with the fields
// alias▮provider▮protocol▮model▮vendor▮priceIn▮priceOut▮quality▮speed
// An empty field stands for null. Without --all, only the models in the top 5 of a
// dimension stay
try {
  const allRows = listModels(await loadConfig(), await loadModels());
  const rows = process.argv.includes('--all')
    ? allRows
    : filterTopModels(allRows);
  _.each(rows, (row) => {
    const { alias, providerName, protocol, model, vendor } = row;
    const fields = [
      alias,
      providerName,
      protocol,
      model,
      vendor,
      row.price?.input,
      row.price?.output,
      row.quality,
      row.speed,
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
