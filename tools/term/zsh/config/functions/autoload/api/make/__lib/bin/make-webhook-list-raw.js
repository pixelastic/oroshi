// make-webhook-list-raw.js
import { parseBinArgs } from '@oroshi/api-shared/parseBinArgs.js';
import { runBin } from '@oroshi/api-shared/runBin.js';
import { setAccount } from '../setAccount.js';
import { webhookListRaw } from '../webhook/webhookListRaw.js';

await runBin(async () => {
  // The text is the first positional argument, the limit is named
  const { positional, named } = parseBinArgs({
    setAccount,
    options: {
      limit: { type: 'string' },
    },
  });
  const output = await webhookListRaw({ query: positional, ...named });
  console.log(output);
});
