// make-connection-rename.js
import { parseBinArgs } from '@oroshi/api-shared/parseBinArgs.js';
import { runBin } from '@oroshi/api-shared/runBin.js';
import { connectionRename } from '../connection/connectionRename.js';
import { setAccount } from '../setAccount.js';

await runBin(async () => {
  // The ID and the new name are the positional arguments
  const {
    _: [id, name],
  } = parseBinArgs({
    setAccount,
    options: {},
  });
  const output = await connectionRename({ id, name });
  console.log(JSON.stringify(output, null, 2));
});
