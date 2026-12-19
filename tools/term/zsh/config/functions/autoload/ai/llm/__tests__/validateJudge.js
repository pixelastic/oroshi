import { __, validateJudge } from '../__lib/validateJudge.js';

describe('validateJudge', () => {
  const pairs = [
    { id: '01-a', diff: 'diff a', good: 'good a', bad: 'bad a' },
    { id: '02-b', diff: 'diff b', good: 'good b', bad: 'bad b' },
  ];
  // The fake judge picks the position of the message that starts with `good`
  const pickGood = ({ first }) => ({
    pick: first.startsWith('good') ? 'A' : 'B',
    cost: 0.5,
  });

  it('reports a perfect judge, with the total cost of the four calls', async () => {
    vi.spyOn(__, 'askJudge').mockImplementation(pickGood);

    const actual = await validateJudge(pairs);

    expect(actual).toEqual({
      cost: 2,
      isReliable: true,
      results: [
        { id: '01-a', pickedGood: [true, true] },
        { id: '02-b', pickedGood: [true, true] },
      ],
    });
  });

  it('asks the judge for each pair in both orders', async () => {
    vi.spyOn(__, 'askJudge').mockImplementation(pickGood);

    await validateJudge([pairs[0]]);

    expect(__).toHaveProperty('askJudge.mock.calls', [
      [{ diff: 'diff a', first: 'good a', second: 'bad a' }],
      [{ diff: 'diff a', first: 'bad a', second: 'good a' }],
    ]);
  });

  it.each([
    { title: 'a bias toward A', pick: () => ({ pick: 'A', cost: 0 }) },
    { title: 'an unreadable verdict', pick: () => ({ pick: null, cost: 0 }) },
  ])('flags the judge as unreliable on $title', async ({ pick }) => {
    vi.spyOn(__, 'askJudge').mockImplementation(pick);

    const { isReliable } = await validateJudge(pairs);

    expect(isReliable).toEqual(false);
  });

  it('names the pair where the judge picked the bad message', async () => {
    vi.spyOn(__, 'askJudge').mockImplementation((call) =>
      call.diff === 'diff b' ? { pick: 'A', cost: 0 } : pickGood(call),
    );

    const { results, isReliable } = await validateJudge(pairs);

    expect(isReliable).toEqual(false);
    expect(results).toEqual([
      { id: '01-a', pickedGood: [true, true] },
      { id: '02-b', pickedGood: [true, false] },
    ]);
  });
});
