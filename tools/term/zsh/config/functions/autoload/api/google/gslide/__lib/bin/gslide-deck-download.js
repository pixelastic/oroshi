// gslide-deck-download.js
import { parseBinArgs } from '@oroshi/api-shared/parseBinArgs.js';
import { runBin } from '@oroshi/api-shared/runBin.js';
import { setAccount } from '@oroshi/google/setAccount.js';
import { deckDownload } from '../deck/deckDownload.js';

await runBin(async () => {
  // The URL or id is the positional argument
  const { positional, named } = parseBinArgs({
    setAccount,
    options: {
      output: { type: 'string' },
    },
  });
  const output = await deckDownload({ deckId: positional, ...named });
  console.log(output);
});
