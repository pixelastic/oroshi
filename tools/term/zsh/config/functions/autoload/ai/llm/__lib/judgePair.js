import { _ } from 'golgoth';
import { askJudge } from './askJudge.js';

export let __;

/**
 * Judge a candidate commit message against a reference, blind and in both orders
 * The judge never learns which message is the reference. The order of the first
 * call is random, and the second call swaps the messages, so a bias toward the
 * first or the second position cancels out
 * @param {object} options - Options
 * @param {string} options.diff - The input of the commit workflow, with the diff
 * @param {string} options.reference - The reference commit message
 * @param {string} options.candidate - The commit message of the Model
 * @returns {Promise<{verdict: string, cost: number}>} win when the candidate wins both calls, loss when the reference wins both, tie in every other case, and the summed cost of the two calls in dollars
 */
export async function judgePair({ diff, reference, candidate }) {
  const candidateFirst = Math.random() < 0.5;

  // One after the other, so a rate limit of the first call slows the second
  const calls = [
    await __.judgeOrder({ diff, reference, candidate, candidateFirst }),
    await __.judgeOrder({
      diff,
      reference,
      candidate,
      candidateFirst: !candidateFirst,
    }),
  ];

  return {
    verdict: __.computeVerdict(_.map(calls, 'candidateWon')),
    cost: _.sumBy(calls, 'cost'),
  };
}

__ = {
  /**
   * Ask the judge once, with the messages in one order
   * @param {object} options - Options
   * @param {string} options.diff - The input of the commit workflow, with the diff
   * @param {string} options.reference - The reference commit message
   * @param {string} options.candidate - The commit message of the Model
   * @param {boolean} options.candidateFirst - Whether the candidate is shown as A
   * @returns {Promise<{candidateWon: boolean|null, cost: number}>} Whether the candidate won, null when the verdict is unreadable, and the cost of the call
   */
  async judgeOrder({ diff, reference, candidate, candidateFirst }) {
    const [first, second] = candidateFirst
      ? [candidate, reference]
      : [reference, candidate];
    const { pick, cost } = await __.askJudge({ diff, first, second });
    return { candidateWon: __.hasCandidateWon(pick, candidateFirst), cost };
  },
  /**
   * Tell whether the judge picked the candidate
   * @param {string|null} pick - Letter picked by the judge, null when unreadable
   * @param {boolean} candidateFirst - Whether the candidate was shown as A
   * @returns {boolean|null} true when the candidate won, false when the reference won, null when unreadable
   */
  hasCandidateWon(pick, candidateFirst) {
    if (pick === null) {
      return null;
    }
    return (pick === 'A') === candidateFirst;
  },
  /**
   * Merge the two results into one verdict
   * @param {Array<boolean|null>} wins - Result of each call, as of hasCandidateWon
   * @returns {string} win, loss or tie
   */
  computeVerdict(wins) {
    if (_.every(wins, (candidateWon) => candidateWon === true)) {
      return 'win';
    }
    if (_.every(wins, (candidateWon) => candidateWon === false)) {
      return 'loss';
    }
    return 'tie';
  },
  askJudge,
};
