// make-webhook-rename.js
import { parseBinArgs } from '@oroshi/api-shared/parseBinArgs.js';
import { runBin } from '@oroshi/api-shared/runBin.js';
import { setAccount } from '../setAccount.js';
import { webhookRename } from '../webhook/webhookRename.js';

await runBin(async () => {
  // The ID and the new name are the positional arguments
  const {
    _: [webhookId, name],
  } = parseBinArgs({
    setAccount,
    options: {},
  });
  const output = await webhookRename({ webhookId, name });
  console.log(JSON.stringify(output, null, 2));
});
