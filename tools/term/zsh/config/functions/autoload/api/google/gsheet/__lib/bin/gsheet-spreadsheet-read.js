// gsheet-spreadsheet-read.js
import { parseBinArgs } from '@oroshi/api-shared/parseBinArgs.js';
import { runBin } from '@oroshi/api-shared/runBin.js';
import { setAccount } from '@oroshi/google/setAccount.js';
import { spreadsheetRead } from '../spreadsheet/spreadsheetRead.js';

await runBin(async () => {
  // The URL or id is the positional argument
  const { positional, named } = parseBinArgs({
    setAccount,
    options: {
      tabId: { type: 'string' },
      range: { type: 'string' },
    },
  });
  const output = await spreadsheetRead({
    spreadsheetId: positional,
    ...named,
  });
  console.log(JSON.stringify(output, null, 2));
});
