// gmail-cc-remove.js
import { parseBinArgs } from '@oroshi/api-shared/parseBinArgs.js';
import { runBin } from '@oroshi/api-shared/runBin.js';
import { setAccount } from '@oroshi/google/setAccount.js';
import { ccRemove } from '../cc/ccRemove.js';

await runBin(async () => {
  // The positional arguments are addresses
  const { _: addresses, named } = parseBinArgs({
    setAccount,
    options: {
      draftId: { type: 'string' },
      all: { type: 'boolean' },
    },
  });
  const draft = await ccRemove({
    draftId: named.draftId,
    addresses,
    all: named.all,
  });
  console.log(JSON.stringify(draft, null, 2));
});
