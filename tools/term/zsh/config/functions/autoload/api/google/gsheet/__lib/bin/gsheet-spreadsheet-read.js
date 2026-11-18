// gsheet-spreadsheet-read.js
import { parseBinArgs } from '@oroshi/api-shared/parseBinArgs.js';
import { runBin } from '@oroshi/api-shared/runBin.js';
import { setAccount } from '@oroshi/google/setAccount.js';
import { spreadsheetRead } from '../spreadsheet/spreadsheetRead.js';

await runBin(async () => {
  // The URL or id is the positional argument
  const { positional } = parseBinArgs({
    setAccount,
    options: {},
  });
  const output = await spreadsheetRead({ spreadsheetId: positional });
  console.log(JSON.stringify(output, null, 2));
});
