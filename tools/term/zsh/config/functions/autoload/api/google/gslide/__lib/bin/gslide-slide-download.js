// gslide-slide-download.js
import { parseBinArgs } from '@oroshi/api-shared/parseBinArgs.js';
import { runBin } from '@oroshi/api-shared/runBin.js';
import { setAccount } from '@oroshi/google/setAccount.js';
import { slideDownload } from '../slide/slideDownload.js';

await runBin(async () => {
  // The URL or id of the Deck is the positional argument
  const { positional, named } = parseBinArgs({
    setAccount,
    options: {
      slideIndex: { type: 'string' },
      slideId: { type: 'string' },
      output: { type: 'string' },
    },
  });
  const output = await slideDownload({ deckId: positional, ...named });
  console.log(output);
});
