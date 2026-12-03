// make-connection-read.js
import { parseBinArgs } from '@oroshi/api-shared/parseBinArgs.js';
import { runBin } from '@oroshi/api-shared/runBin.js';
import { connectionRead } from '../connection/connectionRead.js';
import { setAccount } from '../setAccount.js';

await runBin(async () => {
  // The ID is the positional argument
  const { positional, named } = parseBinArgs({
    setAccount,
    options: {},
  });
  const output = await connectionRead({ id: positional, ...named });
  console.log(JSON.stringify(output, null, 2));
});
