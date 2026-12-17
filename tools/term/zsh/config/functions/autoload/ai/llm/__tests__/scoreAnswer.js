import { loadProblems } from '../__lib/loadProblems.js';
import { scoreAnswer } from '../__lib/scoreAnswer.js';

describe('scoreAnswer', () => {
  describe('JSON problem', () => {
    let problem;
    beforeAll(async () => {
      const problems = await loadProblems();
      problem = problems.find(({ name }) => name === 'json');
    });

    const document = (overrides = {}) => ({
      _name: '3f2b8c1e-5a4d-4e7b-9c6a-1d2e3f4a5b6c',
      data: [
        { title: 'Apple Pie', slug: 'applePie', tags: ['apple'] },
        { title: 'Cherry Tart', slug: 'cherryTart', tags: ['cherry', 'plum'] },
        { title: 'Pear Salad', slug: 'pearSalad', tags: ['pear'] },
      ],
      ...overrides,
    });
    const total = 7;

    it('passes every test on a valid answer', async () => {
      const answer = JSON.stringify(document());

      const actual = await scoreAnswer(problem, answer);

      expect(actual).toEqual({ passed: total, total });
    });

    const [apple, cherry, pear] = document().data;
    it.each([
      {
        title: 'the order test when the objects are not sorted by slug',
        input: document({ data: [pear, apple, cherry] }),
        expected: total - 1,
      },
      {
        title: 'the slug test when a slug is not the camelCase of its title',
        input: document({
          data: [apple, { ...cherry, slug: 'cherry-tart' }, pear],
        }),
        expected: total - 1,
      },
      {
        title: 'the tag test on a tag outside the list',
        input: document({
          data: [apple, cherry, { ...pear, tags: ['banana'] }],
        }),
        expected: total - 1,
      },
      {
        title: 'the count test on two objects',
        input: document({ data: [apple, cherry] }),
        expected: total - 1,
      },
      {
        title: 'the UUID test on a name that is not a UUID',
        input: document({ _name: 'my-document' }),
        expected: total - 1,
      },
      {
        title: 'the key and UUID tests when a top-level key is missing',
        input: { data: document().data },
        expected: total - 2,
      },
    ])('fails $title', async ({ input, expected }) => {
      const actual = await scoreAnswer(problem, JSON.stringify(input));

      expect(actual).toEqual({ passed: expected, total });
    });

    it.each([
      { title: 'a json fence', fence: '```json' },
      { title: 'a bare fence', fence: '```' },
    ])('strips a Markdown code fence ($title)', async ({ fence }) => {
      const answer = `Here is the document:\n\n${fence}\n${JSON.stringify(document(), null, 2)}\n\`\`\`\n\nEnjoy!`;

      const actual = await scoreAnswer(problem, answer);

      expect(actual).toEqual({ passed: total, total });
    });

    it.each([
      { title: 'prose', answer: 'I cannot produce this document.' },
      { title: 'broken JSON', answer: '{"data": [' },
      { title: 'an empty answer', answer: '' },
      { title: 'a blank answer', answer: ' \n ' },
    ])('passes zero tests on $title', async ({ answer }) => {
      const actual = await scoreAnswer(problem, answer);

      expect(actual).toEqual({ passed: 0, total });
    });
  });

  describe('JavaScript problem', () => {
    let problem;
    beforeAll(async () => {
      const problems = await loadProblems();
      problem = problems.find(({ name }) => name === 'javascript');
    });

    // Hand-written implementations of runAll, never code of a Model
    const attempts = `
      async function attempt(task, maxRetries) {
        let error;
        for (let index = 0; index <= maxRetries; index++) {
          try {
            return { status: 'ok', value: await task() };
          } catch (caught) {
            error = caught;
          }
        }
        return { status: 'failed', error };
      }
    `;
    const reference = `${attempts}
      export function runAll(tasks, maxRetries) {
        return Promise.all(tasks.map((task) => attempt(task, maxRetries)));
      }
    `;
    const completionOrder = `${attempts}
      export function runAll(tasks, maxRetries) {
        return new Promise((resolve) => {
          const results = [];
          tasks.forEach(async (task) => {
            results.push(await attempt(task, maxRetries));
            if (results.length === tasks.length) resolve(results);
          });
        });
      }
    `;
    const noRetry = `${attempts}
      export function runAll(tasks) {
        return Promise.all(tasks.map((task) => attempt(task, 0)));
      }
    `;
    const rejecting = `
      async function attempt(task, maxRetries) {
        try {
          return { status: 'ok', value: await task() };
        } catch (error) {
          if (maxRetries === 0) throw error;
          return attempt(task, maxRetries - 1);
        }
      }
      export function runAll(tasks, maxRetries) {
        return Promise.all(tasks.map((task) => attempt(task, maxRetries)));
      }
    `;
    const sequential = `${attempts}
      export async function runAll(tasks, maxRetries) {
        const results = [];
        for (const task of tasks) {
          results.push(await attempt(task, maxRetries));
        }
        return results;
      }
    `;
    const total = 10;

    it('passes every test on a correct implementation', async () => {
      const actual = await scoreAnswer(problem, reference);

      expect(actual).toEqual({ passed: total, total });
    });

    it.each([
      {
        title: 'the order test when results follow the completion order',
        input: completionOrder,
        expected: total - 1,
      },
      {
        title: 'the retry tests when a task is not retried maxRetries times',
        input: noRetry,
        expected: total - 2,
      },
      {
        title: 'the isolation test when one failed task rejects the promise',
        input: rejecting,
        expected: total - 2,
      },
      {
        title: 'the parallel test when the tasks run one after the other',
        input: sequential,
        expected: total - 1,
      },
    ])('fails $title', async ({ input, expected }) => {
      const actual = await scoreAnswer(problem, input);

      expect(actual).toEqual({ passed: expected, total });
    });

    it('strips a Markdown code fence', async () => {
      const answer = `Here is the code:\n\n\`\`\`javascript\n${reference}\n\`\`\`\n`;

      const actual = await scoreAnswer(problem, answer);

      expect(actual).toEqual({ passed: total, total });
    });

    it.each([
      { title: 'a syntax error', answer: 'export function runAll( {' },
      { title: 'prose', answer: 'I cannot write this function.' },
      { title: 'a module without runAll', answer: 'export const a = 1;' },
    ])('passes zero tests on $title', async ({ answer }) => {
      const actual = await scoreAnswer(problem, answer);

      expect(actual).toEqual({ passed: 0, total });
    });
  });

  describe('ZSH problem', () => {
    let problem;
    beforeAll(async () => {
      const problems = await loadProblems();
      problem = problems.find(({ name }) => name === 'zsh');
    });

    // Hand-written scripts, never code of a Model
    const parse =
      'zparseopts -D -E -- a=flagA b=flagB c=flagC z=flagZ t+:=flagT';
    const requireOption = `
      if (( $#flagA + $#flagB + $#flagC == 0 )); then
        print -u2 'missing option'
        exit 2
      fi
    `;
    const forbidZ = `
      if (( $#flagB && $#flagZ )); then
        print -u2 'z is forbidden with b'
        exit 2
      fi
    `;
    // The -t values are the even items of flagT, after each "-t" item
    const printValues = ({
      counterStart = 1,
      value = '${(U)flagT[index]}',
      indexes = 'index = 2; index <= $#flagT; index += 2',
    } = {}) => `
      local count=${counterStart}
      for ((${indexes})); do
        print "$count: ${value}"
        (( count++ ))
      done
    `;
    const script = ({
      checks = [requireOption, forbidZ],
      values = printValues(),
    } = {}) => [parse, ...checks, values].join('\n');
    const reference = script();
    const noRequirement = script({ checks: [forbidZ] });
    const noForbidding = script({ checks: [requireOption] });
    const zeroCounter = script({ values: printValues({ counterStart: 0 }) });
    const lowerCase = script({
      values: printValues({ value: '${flagT[index]}' }),
    });
    const reversed = script({
      values: printValues({
        indexes: 'index = $#flagT; index >= 2; index -= 2',
      }),
    });
    const stdoutError = reference.replaceAll('print -u2', 'print');
    const total = 14;

    it('passes every test on a correct script', async () => {
      const actual = await scoreAnswer(problem, reference);

      expect(actual).toEqual({ passed: total, total });
    });

    it.each([
      {
        title:
          'the tests of a missing option when none of -a, -b, -c is checked',
        input: noRequirement,
        expected: total - 3,
      },
      {
        title: 'the tests of -z when -b and -z are accepted together',
        input: noForbidding,
        expected: total - 3,
      },
      {
        title: 'the counter tests when the counter starts at 0',
        input: zeroCounter,
        expected: total - 4,
      },
      {
        title: 'the order tests when the values are printed in reverse',
        input: reversed,
        expected: total - 3,
      },
      {
        title: 'the case test when the values are not in upper case',
        input: lowerCase,
        expected: total - 1,
      },
      {
        title: 'the error tests when the error goes to stdout',
        input: stdoutError,
        expected: total - 5,
      },
    ])('fails $title', async ({ input, expected }) => {
      const actual = await scoreAnswer(problem, input);

      expect(actual).toEqual({ passed: expected, total });
    });

    it('strips a Markdown code fence', async () => {
      const answer = `Here is the script:\n\n\`\`\`zsh\n${reference}\n\`\`\`\n`;

      const actual = await scoreAnswer(problem, answer);

      expect(actual).toEqual({ passed: total, total });
    });

    it.each([
      { title: 'a syntax error', answer: 'if (( 1 ; then' },
      { title: 'prose', answer: 'I cannot write this script.' },
    ])('passes zero tests on $title', async ({ answer }) => {
      const actual = await scoreAnswer(problem, answer);

      expect(actual).toEqual({ passed: 0, total });
    });
  });

  describe('Go problem', () => {
    let problem;
    beforeAll(async () => {
      const problems = await loadProblems();
      problem = problems.find(({ name }) => name === 'go');
    });

    // Hand-written programs, never code of a Model. Each option breaks one rule
    // of the statement. The program sorts the slots, then merges each slot into
    // the latest merged slot of the same label
    const merge = ({
      copy = 'append([]Slot(nil), slots...)',
      less = `sorted[i].Start < sorted[j].Start ||
          (sorted[i].Start == sorted[j].Start && sorted[i].Label < sorted[j].Label)`,
      differentLabel = 'merged[last].Label != slot.Label',
      overlaps = 'slot.Start <= merged[last].End',
    } = {}) => `
      package slots

      import "sort"

      type Slot struct {
        Start int
        End   int
        Label string
      }

      func Merge(slots []Slot) []Slot {
        sorted := ${copy}
        sort.SliceStable(sorted, func(i, j int) bool {
          return ${less}
        })
        merged := []Slot{}
        for _, slot := range sorted {
          last := len(merged) - 1
          for last >= 0 && ${differentLabel} {
            last--
          }
          if last >= 0 && ${overlaps} {
            if slot.End > merged[last].End {
              merged[last].End = slot.End
            }
            continue
          }
          merged = append(merged, slot)
        }
        return merged
      }
    `;
    const reference = merge();
    const noTouching = merge({ overlaps: 'slot.Start < merged[last].End' });
    const ignoresLabels = merge({ differentLabel: 'false' });
    const startOnly = merge({ less: 'sorted[i].Start < sorted[j].Start' });
    const modifiesInput = merge({ copy: 'slots' });
    const doesNotCompile = `
      package slots

      type Slot struct {
        Start int
        End   int
        Label string
      }

      func Merge(slots []Slot) []Slot {
        return missing
      }
    `;
    const total = 10;

    it('passes every test on a correct implementation', async () => {
      const actual = await scoreAnswer(problem, reference);

      expect(actual).toEqual({ passed: total, total });
    });

    it.each([
      {
        title: 'the touching test when slots that touch are not merged',
        input: noTouching,
        expected: total - 1,
      },
      {
        title: 'the label tests when slots of different labels are merged',
        input: ignoresLabels,
        expected: total - 2,
      },
      {
        title: 'the order test when the result is not sorted by Label',
        input: startOnly,
        expected: total - 1,
      },
      {
        title: 'the input test when the input slice is modified',
        input: modifiesInput,
        expected: total - 1,
      },
    ])('fails $title', async ({ input, expected }) => {
      const actual = await scoreAnswer(problem, input);

      expect(actual).toEqual({ passed: expected, total });
    });

    it('strips a Markdown code fence', async () => {
      const answer = `Here is the code:\n\n\`\`\`go\n${reference}\n\`\`\`\n`;

      const actual = await scoreAnswer(problem, answer);

      expect(actual).toEqual({ passed: total, total });
    });

    it.each([
      { title: 'code that does not compile', answer: doesNotCompile },
      { title: 'prose', answer: 'I cannot write this function.' },
    ])('passes zero tests on $title', async ({ answer }) => {
      const actual = await scoreAnswer(problem, answer);

      expect(actual).toEqual({ passed: 0, total });
    });
  });
});
