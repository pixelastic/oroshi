// gslide-slide-move.js
import { parseBinArgs } from '@oroshi/api-shared/parseBinArgs.js';
import { runBin } from '@oroshi/api-shared/runBin.js';
import { setAccount } from '@oroshi/google/setAccount.js';
import { slideMove } from '../slide/slideMove.js';

await runBin(async () => {
  // The URL or id of the Deck is the positional argument
  const { positional, named } = parseBinArgs({
    setAccount,
    options: {
      slideIndex: { type: 'string' },
      slideId: { type: 'string' },
      to: { type: 'string' },
    },
  });
  const output = await slideMove({ deckId: positional, ...named });
  console.log(JSON.stringify(output, null, 2));
});
