// gmail-cc-add.js
import { parseBinArgs } from '@oroshi/api-shared/parseBinArgs.js';
import { runBin } from '@oroshi/api-shared/runBin.js';
import { setAccount } from '@oroshi/google/setAccount.js';
import { ccAdd } from '../cc/ccAdd.js';

await runBin(async () => {
  // The positional arguments are addresses
  const { _: addresses, named } = parseBinArgs({
    setAccount,
    options: { draftId: { type: 'string' } },
  });
  const draft = await ccAdd({ draftId: named.draftId, addresses });
  console.log(JSON.stringify(draft, null, 2));
});
