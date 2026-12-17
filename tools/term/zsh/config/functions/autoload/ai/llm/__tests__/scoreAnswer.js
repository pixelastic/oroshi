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
});
