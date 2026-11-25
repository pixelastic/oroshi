import { renderUsage } from './renderUsage.js';
import { summarizeUsage } from './summarizeUsage.js';

const [scope, id, mode] = process.argv.slice(2);

try {
  const totals = await summarizeUsage(scope, id);
  console.log(renderUsage({ scope, id, ...totals }, mode));
} catch (error) {
  console.error(error.message);
  process.exitCode = 1;
}
