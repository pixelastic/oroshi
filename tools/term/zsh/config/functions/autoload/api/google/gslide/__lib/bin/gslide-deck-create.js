// gslide-deck-create.js
import { parseBinArgs } from '@oroshi/api-shared/parseBinArgs.js';
import { runBin } from '@oroshi/api-shared/runBin.js';
import { setAccount } from '@oroshi/google/setAccount.js';
import { deckCreate } from '../deck/deckCreate.js';

await runBin(async () => {
  // The title is the positional argument
  const { positional, named } = parseBinArgs({
    setAccount,
    options: {
      directory: { type: 'string' },
    },
  });
  const output = await deckCreate({ title: positional, ...named });
  console.log(JSON.stringify(output, null, 2));
});
