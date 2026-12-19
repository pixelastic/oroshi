import { formatCommitSummary } from '../__lib/formatCommitSummary.js';

describe('formatCommitSummary', () => {
  it.each([
    {
      title: 'a positive score',
      result: { wins: 6, ties: 3, losses: 1, score: 0.5, cost: 0.12345 },
      expected:
        'together/xxx · wins 6 · ties 3 · losses 1 · score 0.5 · judge $0.1235',
    },
    {
      title: 'a negative score',
      result: { wins: 0, ties: 0, losses: 10, score: -1, cost: 0 },
      expected:
        'together/xxx · wins 0 · ties 0 · losses 10 · score -1 · judge $0.0000',
    },
  ])('formats $title', ({ result, expected }) => {
    const actual = formatCommitSummary('together/xxx', result);
    expect(actual).toEqual(expected);
  });
});
