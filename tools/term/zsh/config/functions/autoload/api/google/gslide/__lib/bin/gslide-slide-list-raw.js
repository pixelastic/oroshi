// gslide-slide-list-raw.js
import { parseBinArgs } from '@oroshi/api-shared/parseBinArgs.js';
import { runBin } from '@oroshi/api-shared/runBin.js';
import { setAccount } from '@oroshi/google/setAccount.js';
import { slideListRaw } from '../slide/slideListRaw.js';

await runBin(async () => {
  // The Deck URL or id is the positional argument
  const { positional } = parseBinArgs({
    setAccount,
    options: {},
  });
  const output = await slideListRaw({ deckId: positional });
  console.log(output);
});
