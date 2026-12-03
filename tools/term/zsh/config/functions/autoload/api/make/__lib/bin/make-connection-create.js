// make-connection-create.js
import { parseBinArgs } from '@oroshi/api-shared/parseBinArgs.js';
import { runBin } from '@oroshi/api-shared/runBin.js';
import { connectionCreate } from '../connection/connectionCreate.js';
import { setAccount } from '../setAccount.js';

await runBin(async () => {
  // The content is made of named fields
  const { named } = parseBinArgs({
    setAccount,
    options: {
      name: { type: 'string' },
      service: { type: 'string' },
      scope: { type: 'string', multiple: true },
    },
  });
  const { scope, ...fields } = named;
  const output = await connectionCreate({ ...fields, scopes: scope });
  console.log(JSON.stringify(output, null, 2));
});
