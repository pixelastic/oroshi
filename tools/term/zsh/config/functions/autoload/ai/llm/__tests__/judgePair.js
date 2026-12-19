import { _ } from 'golgoth';
import { __, judgePair } from '../__lib/judgePair.js';

describe('judgePair', () => {
  const diff = 'diff --git a/a.js b/a.js';
  const reference = 'feat(a): add the a module';
  const candidate = 'feat(a): create a.js';

  // The fake judge picks the letter of the position that holds the preferred
  // message, and it reports a cost of 0.5 per call
  const prefer = (preferred) => (call) => ({
    pick: call.first === preferred ? 'A' : 'B',
    cost: 0.5,
  });
  const run = () => judgePair({ diff, reference, candidate });

  beforeEach(() => {
    vi.spyOn(Math, 'random').mockReturnValue(0.1);
  });

  describe('verdict', () => {
    it.each([
      {
        title: 'the candidate wins in both orders',
        pick: prefer(candidate),
        expected: 'win',
      },
      {
        title: 'the reference wins in both orders',
        pick: prefer(reference),
        expected: 'loss',
      },
      {
        title: 'each message wins once',
        pick: () => 'A',
        expected: 'tie',
      },
    ])('returns $expected when $title', async ({ pick, expected }) => {
      let calls = 0;
      vi.spyOn(__, 'askJudge').mockImplementation((call) => {
        calls += 1;
        const answer = pick(call);
        return typeof answer === 'string'
          ? { pick: answer, cost: 0.5 }
          : answer;
      });

      const { verdict } = await run();
      expect(verdict).toEqual(expected);
      expect(calls).toEqual(2);
    });

    it.each([
      { title: 'the first call', unreadable: [true, false] },
      { title: 'the second call', unreadable: [false, true] },
      { title: 'both calls', unreadable: [true, true] },
    ])(
      'returns tie when the verdict of $title is unreadable',
      async ({ unreadable }) => {
        let index = 0;
        vi.spyOn(__, 'askJudge').mockImplementation((call) => {
          const isUnreadable = unreadable[index];
          index += 1;
          return isUnreadable
            ? { pick: null, cost: 0.5 }
            : prefer(candidate)(call);
        });

        const { verdict } = await run();
        expect(verdict).toEqual('tie');
      },
    );
  });

  describe('blindness', () => {
    beforeEach(() => {
      vi.spyOn(__, 'askJudge').mockImplementation(prefer(candidate));
    });

    it('gives the judge only the diff and two unlabeled messages', async () => {
      await run();

      _.each(__.askJudge.mock.calls, ([call]) => {
        expect(_.chain(call).keys().sort().value()).toEqual([
          'diff',
          'first',
          'second',
        ]);
        expect(call).toHaveProperty('diff', diff);
      });
    });

    it('sends the two messages in opposite orders on the two calls', async () => {
      await run();

      const [[firstCall], [secondCall]] = __.askJudge.mock.calls;
      expect([firstCall.first, firstCall.second]).toEqual([
        secondCall.second,
        secondCall.first,
      ]);
      expect([firstCall.first, firstCall.second].sort()).toEqual(
        [reference, candidate].sort(),
      );
    });

    it.each([
      { title: 'a low roll', roll: 0.1, expected: candidate },
      { title: 'a high roll', roll: 0.9, expected: reference },
    ])(
      'puts the $expected message first on the first call after $title',
      async ({ roll, expected }) => {
        Math.random.mockReturnValue(roll);
        await run();

        const [[firstCall]] = __.askJudge.mock.calls;
        expect(firstCall).toHaveProperty('first', expected);
      },
    );
  });

  describe('cost', () => {
    it('returns the summed cost of the two calls', async () => {
      vi.spyOn(__, 'askJudge')
        .mockReturnValueOnce({ pick: 'A', cost: 0.25 })
        .mockReturnValueOnce({ pick: 'B', cost: 0.5 });

      const { cost } = await run();
      expect(cost).toEqual(0.75);
    });
  });

  it('throws when a call throws', async () => {
    vi.spyOn(__, 'askJudge').mockImplementation(() => {
      throw new Error('Rate limit reached (HTTP 429)');
    });

    let actual = null;
    try {
      await run();
    } catch (error) {
      actual = error;
    }
    expect(actual).toHaveProperty('message', 'Rate limit reached (HTTP 429)');
  });
});
