import { formatCommitProgress } from '../__lib/formatCommitProgress.js';

describe('formatCommitProgress', () => {
  it.each([
    {
      title: 'the first fixture done',
      event: { done: 1, total: 10, wins: 1, ties: 0, losses: 0, cost: 0.0123 },
      expected: '[ 1/10 ] together/xxx · wins 1 · ties 0 · losses 0 · $0.012',
    },
    {
      title: 'a run in progress',
      event: { done: 7, total: 10, wins: 3, ties: 2, losses: 2, cost: 0.2 },
      expected: '[ 7/10 ] together/xxx · wins 3 · ties 2 · losses 2 · $0.200',
    },
  ])('formats $title', ({ event, expected }) => {
    const actual = formatCommitProgress('together/xxx', event);
    expect(actual).toEqual(expected);
  });
});
