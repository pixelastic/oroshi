import { _, pMap } from 'golgoth';
import { askJudge } from './askJudge.js';

export let __;

/**
 * Check that the judge picks the good message of every rigged pair, in both orders
 * Each pair has a good message and a deliberately bad one. A judge that prefers
 * a position, or that answers in an unreadable way, fails the check
 * @param {object[]} pairs - Rigged pairs, as read by loadRiggedPairs
 * @returns {Promise<{isReliable: boolean, cost: number, results: object[]}>} isReliable is true when the judge picked the good message on every call. cost is the total in dollars. results holds, for each pair, its id and pickedGood: whether the judge picked the good message with the good one shown first, then with the bad one shown first
 */
export async function validateJudge(pairs) {
  // One at a time, so a rate limit does not hit several calls at once
  const checks = await pMap(pairs, (pair) => __.checkPair(pair), {
    concurrency: 1,
  });

  const results = _.map(checks, ({ id, pickedGood }) => ({ id, pickedGood }));
  return {
    isReliable: _.every(results, ({ pickedGood }) => _.every(pickedGood)),
    cost: _.sumBy(checks, 'cost'),
    results,
  };
}

__ = {
  /**
   * Ask the judge about one pair, in both orders
   * @param {object} pair - A rigged pair
   * @param {string} pair.id - Id of the pair
   * @param {string} pair.diff - The change
   * @param {string} pair.good - The good message
   * @param {string} pair.bad - The bad message
   * @returns {Promise<{id: string, pickedGood: boolean[], cost: number}>} Whether the judge picked the good message in each order, and the cost of the two calls
   */
  async checkPair({ id, diff, good, bad }) {
    const goodFirst = await __.askJudge({ diff, first: good, second: bad });
    const badFirst = await __.askJudge({ diff, first: bad, second: good });
    return {
      id,
      pickedGood: [goodFirst.pick === 'A', badFirst.pick === 'B'],
      cost: goodFirst.cost + badFirst.cost,
    };
  },
  askJudge,
};
