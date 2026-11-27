// gslide-slide-create.js
import { parseBinArgs } from '@oroshi/api-shared/parseBinArgs.js';
import { runBin } from '@oroshi/api-shared/runBin.js';
import { setAccount } from '@oroshi/google/setAccount.js';
import { slideCreate } from '../slide/slideCreate.js';

await runBin(async () => {
  // The URL or id of the Deck is the positional argument
  const { positional, named } = parseBinArgs({
    setAccount,
    options: {
      slideIndex: { type: 'string' },
    },
  });
  const output = await slideCreate({ deckId: positional, ...named });
  console.log(JSON.stringify(output, null, 2));
});
