// make-webhook-create.js
import { parseBinArgs } from '@oroshi/api-shared/parseBinArgs.js';
import { runBin } from '@oroshi/api-shared/runBin.js';
import { setAccount } from '../setAccount.js';
import { webhookCreate } from '../webhook/webhookCreate.js';

await runBin(async () => {
  // The name is the positional argument
  const { positional } = parseBinArgs({
    setAccount,
    options: {},
  });
  const output = await webhookCreate({ name: positional });
  console.log(JSON.stringify(output, null, 2));
});
