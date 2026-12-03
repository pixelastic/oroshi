// make-webhook-enable.js
import { parseBinArgs } from '@oroshi/api-shared/parseBinArgs.js';
import { runBin } from '@oroshi/api-shared/runBin.js';
import { setAccount } from '../setAccount.js';
import { webhookEnable } from '../webhook/webhookEnable.js';

await runBin(async () => {
  // The id is the positional argument
  const { positional, named } = parseBinArgs({
    setAccount,
    options: {},
  });
  const output = await webhookEnable({ webhookId: positional, ...named });
  console.log(JSON.stringify(output, null, 2));
});
