import { consoleError, exit } from 'firost';
import { delaySrt } from './delaySrt.js';

const [filepath, delay] = process.argv.slice(2);

try {
  await delaySrt(filepath, Number(delay));
} catch (error) {
  consoleError(error.message);
  exit(1);
}
