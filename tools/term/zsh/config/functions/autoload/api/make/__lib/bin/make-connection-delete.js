// make-connection-delete.js
import { parseBinArgs } from '@oroshi/api-shared/parseBinArgs.js';
import { runBin } from '@oroshi/api-shared/runBin.js';
import { connectionDelete } from '../connection/connectionDelete.js';
import { setAccount } from '../setAccount.js';

await runBin(async () => {
  // The ID is the positional argument
  const { positional, named } = parseBinArgs({
    setAccount,
    options: {
      force: { type: 'boolean' },
    },
  });
  const output = await connectionDelete({ id: positional, ...named });
  console.log(output);
});
