import { _ } from 'golgoth';
import { loadRiggedPairs } from '../loadRiggedPairs.js';
import { validateJudge } from '../validateJudge.js';

// Called by the llm-judge-validate wrapper. It calls the real judge, which costs money
try {
  const pairs = await loadRiggedPairs();
  const { isReliable, cost, results } = await validateJudge(pairs);

  _.each(results, ({ id, pickedGood }) => {
    const [goodFirst, badFirst] = _.map(pickedGood, (picked) =>
      picked ? 'ok' : 'WRONG',
    );
    console.log(`${id}: good first ${goodFirst}, bad first ${badFirst}`);
  });
  console.log(
    isReliable
      ? 'The judge picked the good message every time.'
      : 'The judge picked a bad message at least once. Do not trust it.',
  );
  console.log(`Cost: $${cost.toFixed(4)}`);
  process.exitCode = isReliable ? 0 : 1;
} catch (error) {
  console.error(error.message);
  process.exitCode = 1;
}
