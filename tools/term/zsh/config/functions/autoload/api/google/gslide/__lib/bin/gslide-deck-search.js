// gslide-deck-search.js
import { parseBinArgs } from '@oroshi/api-shared/parseBinArgs.js';
import { runBin } from '@oroshi/api-shared/runBin.js';
import { setAccount } from '@oroshi/google/setAccount.js';
import { deckSearch } from '../deck/deckSearch.js';

await runBin(async () => {
  // The text to find in the title is the positional argument. The limit stays
  // a string, so that the module reports a bad value
  const { positional, named } = parseBinArgs({
    setAccount,
    options: {
      limit: { type: 'string' },
    },
  });
  const output = await deckSearch({ query: positional, ...named });
  console.log(JSON.stringify(output, null, 2));
});
