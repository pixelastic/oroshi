// make-connection-verify.js
import { parseBinArgs } from '@oroshi/api-shared/parseBinArgs.js';
import { runBin } from '@oroshi/api-shared/runBin.js';
import { connectionVerify } from '../connection/connectionVerify.js';
import { setAccount } from '../setAccount.js';

await runBin(async () => {
  // The ID is the positional argument
  const { positional } = parseBinArgs({
    setAccount,
    options: {},
  });
  const output = await connectionVerify({ id: positional });
  console.log(output);
});
