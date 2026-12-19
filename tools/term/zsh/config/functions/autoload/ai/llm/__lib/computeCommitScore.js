import { _ } from 'golgoth';

/**
 * Count the verdicts of the fixtures and compute the commit score
 * @param {string[]} verdicts - One verdict per fixture: win, tie or loss
 * @returns {{wins: number, ties: number, losses: number, score: number}} The counts, and the score from -1 to 1: (wins - losses) divided by the number of fixtures
 */
export function computeCommitScore(verdicts) {
  const wins = _.filter(verdicts, (verdict) => verdict === 'win').length;
  const ties = _.filter(verdicts, (verdict) => verdict === 'tie').length;
  const losses = _.filter(verdicts, (verdict) => verdict === 'loss').length;
  return { wins, ties, losses, score: (wins - losses) / verdicts.length };
}
