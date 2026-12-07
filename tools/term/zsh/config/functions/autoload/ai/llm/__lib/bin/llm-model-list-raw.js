import { listModels } from '../listModels.js';
import { loadConfig } from '../loadConfig.js';

// Called by the llm-model-list-raw wrapper. One line per alias, with the fields
// alias▮provider▮protocol▮model▮vendor
try {
  const rows = listModels(await loadConfig());
  for (const { alias, providerName, protocol, model, vendor } of rows) {
    console.log([alias, providerName, protocol, model, vendor].join('▮'));
  }
} catch (error) {
  console.error(error.message);
  process.exitCode = 1;
}
