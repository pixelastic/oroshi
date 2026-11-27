// gslide-deck-move.js
import { parseBinArgs } from '@oroshi/api-shared/parseBinArgs.js';
import { runBin } from '@oroshi/api-shared/runBin.js';
import { setAccount } from '@oroshi/google/setAccount.js';
import { deckMove } from '../deck/deckMove.js';

await runBin(async () => {
  // The URL or id is the positional argument
  const { positional, named } = parseBinArgs({
    setAccount,
    options: {
      directory: { type: 'string' },
    },
  });
  const output = await deckMove({ deckId: positional, ...named });
  console.log(JSON.stringify(output, null, 2));
});
