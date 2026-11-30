import { buildReport } from './buildReport.js';
import { exportUsage } from './exportUsage.js';

const [databasePath, htmlPath] = process.argv.slice(2);

try {
  const { exported, skipped } = await exportUsage(databasePath);
  console.error(`Exported ${exported} session files, ${skipped} unchanged`);
  await buildReport(databasePath, htmlPath);
} catch (error) {
  console.error(error.message);
  process.exitCode = 1;
}
