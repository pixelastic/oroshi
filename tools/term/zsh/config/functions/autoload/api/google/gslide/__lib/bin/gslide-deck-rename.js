// gslide-deck-rename.js
import { parseBinArgs } from '@oroshi/api-shared/parseBinArgs.js';
import { runBin } from '@oroshi/api-shared/runBin.js';
import { setAccount } from '@oroshi/google/setAccount.js';
import { deckRename } from '../deck/deckRename.js';

await runBin(async () => {
  // The URL or id is the first positional argument, the new title the second
  const { _: positionals } = parseBinArgs({
    setAccount,
    options: {},
  });
  const [deckId, title] = positionals;
  const output = await deckRename({ deckId, title });
  console.log(JSON.stringify(output, null, 2));
});
