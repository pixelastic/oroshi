import { _ } from 'golgoth';
import { summarizeUsage } from './summarizeUsage.js';

const [, identifier] = process.argv.slice(2);

try {
  const totals = await summarizeUsage(identifier);
  _.each(totals, (value, type) => {
    console.log(`${type}: ${value.toLocaleString('en-US')}`);
  });
} catch (error) {
  console.error(error.message);
  process.exitCode = 1;
}
