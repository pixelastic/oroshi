// make-webhook-delete.js
import { parseBinArgs } from '@oroshi/api-shared/parseBinArgs.js';
import { runBin } from '@oroshi/api-shared/runBin.js';
import { setAccount } from '../setAccount.js';
import { webhookDelete } from '../webhook/webhookDelete.js';

await runBin(async () => {
  // The id is the positional argument
  const { positional, named } = parseBinArgs({
    setAccount,
    options: {
      force: { type: 'boolean' },
    },
  });
  const output = await webhookDelete({ webhookId: positional, ...named });
  console.log(output);
});
