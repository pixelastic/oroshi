import { parseSubtitleOptions } from './parseSubtitleOptions.js';

try {
  console.log(JSON.stringify(parseSubtitleOptions(process.argv.slice(2))));
} catch (error) {
  console.error(error.message);
  process.exit(1);
}
