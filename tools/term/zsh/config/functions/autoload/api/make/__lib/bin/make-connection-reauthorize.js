// make-connection-reauthorize.js
import { parseBinArgs } from '@oroshi/api-shared/parseBinArgs.js';
import { runBin } from '@oroshi/api-shared/runBin.js';
import { connectionReauthorize } from '../connection/connectionReauthorize.js';
import { setAccount } from '../setAccount.js';

await runBin(async () => {
  // The ID is the positional argument
  const { positional, named } = parseBinArgs({
    setAccount,
    options: {
      scope: { type: 'string', multiple: true },
    },
  });
  const output = await connectionReauthorize({
    id: positional,
    scopes: named.scope,
  });
  console.log(JSON.stringify(output, null, 2));
});
