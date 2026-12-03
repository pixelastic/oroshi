// make-webhook-read.js
import { parseBinArgs } from '@oroshi/api-shared/parseBinArgs.js';
import { runBin } from '@oroshi/api-shared/runBin.js';
import { setAccount } from '../setAccount.js';
import { webhookRead } from '../webhook/webhookRead.js';

await runBin(async () => {
  // The ID or the URL is the positional argument
  const { positional, named } = parseBinArgs({
    setAccount,
    options: {},
  });
  const output = await webhookRead({ idOrUrl: positional, ...named });
  console.log(JSON.stringify(output, null, 2));
});
