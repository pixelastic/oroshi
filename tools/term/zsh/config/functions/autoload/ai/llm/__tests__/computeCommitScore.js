import { computeCommitScore } from '../__lib/computeCommitScore.js';

describe('computeCommitScore', () => {
  it.each([
    {
      title: 'the candidate wins every fixture',
      verdicts: Array(10).fill('win'),
      expected: { wins: 10, ties: 0, losses: 0, score: 1 },
    },
    {
      title: 'the candidate loses every fixture',
      verdicts: Array(10).fill('loss'),
      expected: { wins: 0, ties: 0, losses: 10, score: -1 },
    },
    {
      title: 'every fixture is a tie',
      verdicts: Array(10).fill('tie'),
      expected: { wins: 0, ties: 10, losses: 0, score: 0 },
    },
    {
      title: 'wins, ties and losses are mixed',
      verdicts: [
        ...Array(5).fill('win'),
        ...Array(3).fill('tie'),
        ...Array(2).fill('loss'),
      ],
      expected: { wins: 5, ties: 3, losses: 2, score: 0.3 },
    },
  ])('counts $title', ({ verdicts, expected }) => {
    const actual = computeCommitScore(verdicts);
    expect(actual).toEqual(expected);
  });
});
