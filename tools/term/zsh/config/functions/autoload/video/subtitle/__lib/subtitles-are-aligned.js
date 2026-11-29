import { consoleError, exit } from 'firost';
import { checkAlignment } from './checkAlignment.js';

const [candidate, reference] = process.argv.slice(2);

try {
  const verdict = await checkAlignment(candidate, reference);
  console.info(JSON.stringify(verdict));
  exit(verdict.level === 'aligned' ? 0 : 1);
} catch (error) {
  consoleError(error.message);
  exit(1);
}
